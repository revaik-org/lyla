// Lyla's ears with TinyASR: listens to the microphone and writes what it hears. Runs on macOS, Windows and Linux.
// It speaks the same lines as the Swift `ears`, so Lyla can use either.
// Commands come in on stdin, one a line: start, stop (use what was said), cancel.
// Answers go out on stdout, one JSON object a line: ready, level, words (so far), done, error.
// `ears-tiny --models DIR --lang en` picks the folder for the model files and the language.
// `--file speech.wav` plays a file in place of the microphone, for tests.
use std::io::{BufRead, Write};
use std::path::{Path, PathBuf};
use std::sync::mpsc;
use std::time::{Duration, Instant, SystemTime};

use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use tinyasr::{Event, Models, Options, Session, Word};

const RATE: u32 = tinyasr::SAMPLE_RATE;
const MODELS_JSON: &str = "https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models.json";
/// Speech is over when the words have not changed for this long, if the end-of-turn head has not said so first.
const PAUSE: Duration = Duration::from_millis(2200);
/// With nothing said for this long, the microphone turns off.
const PATIENCE: Duration = Duration::from_secs(20);
/// The list of models is fetched again after a day.
const STALE: Duration = Duration::from_secs(24 * 3600);

fn say(kind: &str, text: &str, level: f32) {
    let line = serde_json::json!({ "kind": kind, "text": text, "level": level });
    let mut out = std::io::stdout().lock();
    let _ = writeln!(out, "{line}");
    let _ = out.flush();
}

enum Msg {
    Command(String),
    Audio(Vec<f32>),
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let arg = |name: &str| args.iter().position(|a| a == name).and_then(|i| args.get(i + 1)).cloned();
    let lang = arg("--lang").unwrap_or_else(|| "en".into());
    let dir = arg("--models").map(PathBuf::from).unwrap_or_else(default_dir);
    let file = arg("--file").map(PathBuf::from);

    let models = match prepare(&dir, &lang) {
        Ok(m) => m,
        Err(e) => {
            say("error", &format!("TinyASR did not load: {e}"), 0.0);
            std::process::exit(1);
        }
    };
    say("ready", "", 0.0);

    let (tx, rx) = mpsc::channel::<Msg>();
    let commands = tx.clone();
    // Lyla closes the pipe when she quits, and then this ends too.
    std::thread::spawn(move || {
        for line in std::io::stdin().lock().lines() {
            let Ok(line) = line else { break };
            if commands.send(Msg::Command(line.trim().to_string())).is_err() { break }
        }
        std::process::exit(0);
    });

    let mut ears = Ears { models: &models, lang, file, tx, round: None };
    loop {
        match rx.recv_timeout(Duration::from_millis(250)) {
            Ok(Msg::Command(c)) => match c.as_str() {
                "start" => ears.start(),
                "stop" => ears.finish(),
                "cancel" => ears.round = None,
                _ => {}
            },
            Ok(Msg::Audio(samples)) => ears.hear(&samples),
            Err(mpsc::RecvTimeoutError::Timeout) => {}
            Err(mpsc::RecvTimeoutError::Disconnected) => break,
        }
        ears.check_pause();
    }
}

/// One time the microphone is on: the session, what it has said so far, and when that last changed.
struct Round<'m> {
    session: Session<'m>,
    committed: Vec<Word>,
    partial: Vec<Word>,
    words: String,
    changed: Instant,
    done: bool,
    // Dropping these stops the audio.
    _input: Input,
}

enum Input {
    // Held only so the stream stays open.
    Mic(#[allow(dead_code)] cpal::Stream),
    File(std::sync::Arc<std::sync::atomic::AtomicBool>),
}

impl Drop for Input {
    fn drop(&mut self) {
        if let Input::File(stop) = self { stop.store(true, std::sync::atomic::Ordering::Relaxed) }
    }
}

struct Ears<'m> {
    models: &'m Models,
    lang: String,
    file: Option<PathBuf>,
    tx: mpsc::Sender<Msg>,
    round: Option<Round<'m>>,
}

impl<'m> Ears<'m> {
    fn start(&mut self) {
        self.round = None;
        let session = match Session::new(self.models, &self.lang, Options::default()) {
            Ok(s) => s,
            Err(e) => return say("error", &format!("TinyASR cannot listen in \"{}\": {e}", self.lang), 0.0),
        };
        let input = match &self.file {
            Some(f) => play(f, self.tx.clone()),
            None => open_mic(self.tx.clone()),
        };
        match input {
            Ok(input) => {
                self.round = Some(Round { session, committed: vec![], partial: vec![], words: String::new(), changed: Instant::now(), done: false, _input: input })
            }
            Err(e) => say("error", &e, 0.0),
        }
    }

    fn hear(&mut self, samples: &[f32]) {
        let Some(r) = self.round.as_mut() else { return };
        let power = samples.iter().map(|x| x * x).sum::<f32>() / samples.len().max(1) as f32;
        // -55 dB is a quiet room and -15 dB is a close voice.
        say("level", "", ((10.0 * (power + 1e-9).log10() + 55.0) / 40.0).clamp(0.0, 1.0));
        let events = r.session.push(samples);
        r.take(events);
        if r.done { self.finish() }
    }

    fn check_pause(&mut self) {
        let Some(r) = self.round.as_ref() else { return };
        if r.changed.elapsed() > if r.words.is_empty() { PATIENCE } else { PAUSE } { self.finish() }
    }

    /// Turns the microphone off and says everything that was heard.
    fn finish(&mut self) {
        let Some(mut r) = self.round.take() else { return };
        drop(std::mem::replace(&mut r._input, Input::File(Default::default())));
        let events = r.session.finish();
        r.take(events);
        r.partial.clear();
        say("done", &text(&r.committed), 0.0);
    }
}

impl Round<'_> {
    fn take(&mut self, events: Vec<Event>) {
        for e in events {
            match e {
                Event::Commit(w) => { self.committed.extend(w); self.partial.clear() }
                Event::Replace(w) => self.committed = w,
                Event::Partial { open, tail } => self.partial = open.into_iter().chain(tail).collect(),
                // The end-of-turn head is sure the speaker has finished.
                Event::Eou { p, .. } => if p > 0.5 && !self.committed.is_empty() { self.done = true },
                #[allow(unreachable_patterns)]
                _ => {}
            }
        }
        let all: Vec<Word> = self.committed.iter().chain(self.partial.iter()).cloned().collect();
        let now = text(&all);
        if now != self.words {
            self.words = now;
            self.changed = Instant::now();
            say("words", &self.words, 0.0);
        }
    }
}

fn text(words: &[Word]) -> String {
    let mut out = String::new();
    for w in words {
        if !out.is_empty() && !w.join && !out.ends_with('\n') { out.push(' ') }
        out.push_str(&w.text);
    }
    out.trim().to_string()
}

// ---- The microphone and test files

fn open_mic(tx: mpsc::Sender<Msg>) -> Result<Input, String> {
    let device = cpal::default_host().default_input_device().ok_or("I found no microphone.")?;
    let config = device.default_input_config().map_err(|e| format!("I cannot use the microphone: {e}"))?;
    let channels = config.channels() as usize;
    let rate = config.sample_rate();
    let mut resample = Resampler::new(rate);
    let mut send = move |mono: Vec<f32>| { let _ = tx.send(Msg::Audio(resample.push(&mono))); };
    let fail = |e| eprintln!("ears-tiny: {e}");
    let format = config.sample_format();
    let sc: cpal::StreamConfig = config.into();
    let stream = match format {
        cpal::SampleFormat::F32 => device.build_input_stream(sc, move |d: &[f32], _: &_| send(mix(d, channels, |x| x)), fail, None),
        cpal::SampleFormat::I16 => device.build_input_stream(sc, move |d: &[i16], _: &_| send(mix(d, channels, |x| x as f32 / 32768.0)), fail, None),
        cpal::SampleFormat::U16 => device.build_input_stream(sc, move |d: &[u16], _: &_| send(mix(d, channels, |x| (x as f32 - 32768.0) / 32768.0)), fail, None),
        cpal::SampleFormat::I32 => device.build_input_stream(sc, move |d: &[i32], _: &_| send(mix(d, channels, |x| x as f32 / 2147483648.0)), fail, None),
        other => return Err(format!("The microphone gives {other:?} samples, which I cannot read.")),
    }
    .map_err(|e| format!("I cannot hear you. Check that Lyla may use the microphone. ({e})"))?;
    stream.play().map_err(|e| format!("I cannot start the microphone: {e}"))?;
    Ok(Input::Mic(stream))
}

fn mix<T: Copy>(data: &[T], channels: usize, f: impl Fn(T) -> f32) -> Vec<f32> {
    data.chunks(channels.max(1)).map(|c| c.iter().map(|&x| f(x)).sum::<f32>() / c.len() as f32).collect()
}

/// Plays a WAV file in real time, then ten seconds of silence, as if someone spoke it.
fn play(path: &Path, tx: mpsc::Sender<Msg>) -> Result<Input, String> {
    let mut samples = read_wav(path)?;
    samples.extend(std::iter::repeat_n(0.0, RATE as usize * 10));
    let stop = std::sync::Arc::new(std::sync::atomic::AtomicBool::new(false));
    let stopped = stop.clone();
    std::thread::spawn(move || {
        for chunk in samples.chunks(RATE as usize / 20) {
            if stopped.load(std::sync::atomic::Ordering::Relaxed) || tx.send(Msg::Audio(chunk.to_vec())).is_err() { return }
            std::thread::sleep(Duration::from_millis(50));
        }
    });
    Ok(Input::File(stop))
}

/// A 16-bit PCM WAV file as 16 kHz mono.
fn read_wav(path: &Path) -> Result<Vec<f32>, String> {
    let b = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    if b.len() < 12 || &b[0..4] != b"RIFF" || &b[8..12] != b"WAVE" { return Err("That is not a WAV file.".into()) }
    let (mut at, mut channels, mut rate, mut bits) = (12, 1usize, RATE, 16u16);
    while at + 8 <= b.len() {
        let size = u32::from_le_bytes(b[at + 4..at + 8].try_into().unwrap()) as usize;
        let body = &b[at + 8..(at + 8 + size).min(b.len())];
        match &b[at..at + 4] {
            b"fmt " if body.len() >= 16 => {
                channels = u16::from_le_bytes([body[2], body[3]]) as usize;
                rate = u32::from_le_bytes(body[4..8].try_into().unwrap());
                bits = u16::from_le_bytes([body[14], body[15]]);
            }
            b"data" => {
                if bits != 16 { return Err("Only 16-bit WAV files can be played.".into()) }
                let pcm: Vec<f32> = body.chunks_exact(2).map(|s| i16::from_le_bytes([s[0], s[1]]) as f32 / 32768.0).collect();
                return Ok(Resampler::new(rate).push(&mix(&pcm, channels, |x| x)));
            }
            _ => {}
        }
        at += 8 + size + size % 2;
    }
    Err("The WAV file has no sound in it.".into())
}

/// Linear resampling to 16 kHz, good enough for speech, carried across chunks.
struct Resampler { step: f64, at: f64, last: f32 }

impl Resampler {
    fn new(rate: u32) -> Resampler { Resampler { step: rate as f64 / RATE as f64, at: 1.0, last: 0.0 } }

    fn push(&mut self, x: &[f32]) -> Vec<f32> {
        if self.step == 1.0 { return x.to_vec() }
        let mut out = Vec::with_capacity((x.len() as f64 / self.step) as usize + 1);
        // `at` indexes [last, x...]: 0 is the last sample of the chunk before, so a step can span two chunks.
        let get = |i: usize| if i == 0 { self.last } else { x[i - 1] };
        let mut at = self.at;
        while at < x.len() as f64 {
            let i = at.floor() as usize;
            let (a, b) = (get(i), get(i + 1));
            out.push(a + (b - a) * (at - at.floor()) as f32);
            at += self.step;
        }
        self.at = at - x.len() as f64;
        if let Some(&l) = x.last() { self.last = l }
        out
    }
}

// ---- The model files

fn default_dir() -> PathBuf {
    let home = std::env::var_os("LYLA_HOME").map(PathBuf::from).unwrap_or_else(|| {
        let h = std::env::var_os("HOME").or_else(|| std::env::var_os("USERPROFILE")).unwrap_or_else(|| ".".into());
        PathBuf::from(h).join("Lyla")
    });
    home.join("models")
}

/// Downloads what is missing, then loads the speech model for `lang` and the voice detector.
fn prepare(dir: &Path, lang: &str) -> Result<Models, String> {
    std::fs::create_dir_all(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    let list = model_list(dir)?;
    let asr = fetch(dir, pick(&list, lang).ok_or_else(|| format!("there is no model for the language \"{lang}\"."))?)?;
    let vad = fetch(dir, pick(&list, "silero-vad").ok_or("there is no voice detector in the list.")?)?;
    let mut models = Models::load_file(&asr, &vad).map_err(|e| {
        // A broken file is fetched again next time.
        let _ = std::fs::remove_file(&asr);
        e.to_string()
    })?;
    models.set_threads(std::thread::available_parallelism().map(|n| n.get().min(4)).unwrap_or(1));
    Ok(models)
}

/// The list of files, from the copy saved here when it is fresh or GitHub is out of reach.
fn model_list(dir: &Path) -> Result<Vec<serde_json::Value>, String> {
    let saved = dir.join("models.json");
    let fresh = std::fs::metadata(&saved).and_then(|m| m.modified()).ok()
        .and_then(|t| SystemTime::now().duration_since(t).ok()).is_some_and(|age| age < STALE);
    if !fresh { let _ = download(MODELS_JSON, &saved); }
    let text = std::fs::read_to_string(&saved).map_err(|_| "I could not get the list of models. Check the internet connection.".to_string())?;
    serde_json::from_str::<Vec<serde_json::Value>>(&text).map_err(|e| format!("the list of models is broken: {e}"))
}

/// The entry for `code`: the highest version this library can read, as TinyASR's INTEGRATION.md asks.
fn pick<'a>(list: &'a [serde_json::Value], code: &str) -> Option<&'a serde_json::Value> {
    let same = |c: &str| c.replace('_', "-").eq_ignore_ascii_case(&code.replace('_', "-"));
    let mut best: Option<&serde_json::Value> = None;
    for e in list {
        let v = e["version"].as_u64().unwrap_or(u64::MAX);
        if v > tinyasr::version() as u64 { continue }
        let has = e["languages"].as_array().is_some_and(|l| l.iter().any(|c| c.as_str().is_some_and(same)));
        if has && best.is_none_or(|b| v > b["version"].as_u64().unwrap_or(0)) { best = Some(e) }
    }
    best
}

/// The unpacked file of an entry, downloaded and unpacked first if it is missing or a newer one came out.
fn fetch(dir: &Path, entry: &serde_json::Value) -> Result<PathBuf, String> {
    let url = entry["model"].as_str().ok_or("a model in the list has no link.")?;
    let name = url.rsplit('/').next().unwrap_or("model").trim_end_matches(".gz");
    let path = dir.join(name);
    let source = dir.join(format!("{name}.source"));
    if path.exists() && std::fs::read_to_string(&source).is_ok_and(|s| s.trim() == url) { return Ok(path) }
    let packed = dir.join(format!("{name}.gz.part"));
    download(url, &packed)?;
    let unpacked = dir.join(format!("{name}.part"));
    let result = (|| {
        let mut input = flate2::read::GzDecoder::new(std::fs::File::open(&packed)?);
        let mut output = std::fs::File::create(&unpacked)?;
        std::io::copy(&mut input, &mut output)?;
        output.sync_all()
    })();
    let _ = std::fs::remove_file(&packed);
    result.map_err(|e| format!("I could not unpack {name}: {e}"))?;
    // Renamed in one step, so a download that was cut off never looks finished.
    std::fs::rename(&unpacked, &path).map_err(|e| format!("{}: {e}", path.display()))?;
    let _ = std::fs::write(&source, url);
    Ok(path)
}

/// curl is on every Mac, on Windows 10 and later, and on nearly every Linux.
fn download(url: &str, to: &Path) -> Result<(), String> {
    let ok = std::process::Command::new("curl").args(["-fsSL", "--retry", "2", "-o"]).arg(to).arg(url)
        .stdin(std::process::Stdio::null()).status().map(|s| s.success()).unwrap_or(false);
    if ok { Ok(()) } else { let _ = std::fs::remove_file(to); Err(format!("I could not download {url}. Check the internet connection.")) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn resampling_keeps_the_length_and_the_shape() {
        let x: Vec<f32> = (0..48_000).map(|i| (i as f32 / 48.0).sin()).collect();
        let mut r = Resampler::new(48_000);
        let out: Vec<f32> = x.chunks(480).flat_map(|c| r.push(c)).collect();
        assert!((out.len() as i64 - 16_000).abs() <= 1);
        assert!((out[1000] - (3000.0f32 / 48.0).sin()).abs() < 0.01);
    }

    #[test]
    fn the_newest_readable_model_wins() {
        let v = tinyasr::version() as u64;
        let list: Vec<serde_json::Value> = serde_json::from_str(&format!(
            r#"[{{"languages":["en","ru"],"model":"a","version":{v}}},{{"languages":["en"],"model":"b","version":{}}},{{"languages":["ml"],"model":"c","version":{v}}}]"#, v + 1)).unwrap();
        assert_eq!(pick(&list, "EN").unwrap()["model"], "a");
        assert_eq!(pick(&list, "ml").unwrap()["model"], "c");
        assert!(pick(&list, "fr").is_none());
    }

    #[test]
    fn words_join_with_spaces_except_joined_ones() {
        let w = |t: &str, join| Word { text: t.into(), start: 0.0, end: 0.0, join };
        assert_eq!(text(&[w("Hello,", false), w("world.", false)]), "Hello, world.");
        assert_eq!(text(&[w("你", false), w("好", true)]), "你好");
    }
}
