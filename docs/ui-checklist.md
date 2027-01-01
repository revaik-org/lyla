# UI checklist

Check every change to a page against this list before you say it is done. It was written for websites and web apps, and it holds for Lyla's window too. Where it says "server", read "the model, an agent, sync or T3 Code".

Every page that shows data has five versions to design and test: loading, empty, error, overflow and loaded.

## Loading

- Keep the dock, the page title and search visible while something loads.
- Use skeletons shaped like the real content instead of a spinner, so nothing moves when the data arrives.
- Show a loading sign only when the wait is long enough to notice.
- Show progress for long work, such as a model download or an agent run.
- Keep the old data visible while it refreshes.

## Empty

- Give each situation its own empty state: the first visit, a search with no results, and everything done.
- Use a short headline, one sentence that explains, and one primary button.
- Add an icon or the mascot where it helps.

## Errors

- Say what failed and why, when that is known. Never "Something went wrong".
- Offer Try again.
- Show an error ID with a copy button when there is one.
- Show the error in the part that failed, and keep the rest of the page working.

## Partial errors

- One failing agent, account or section does not break the page.
- Keep a warning on screen while a problem is unresolved.
- Say clearly when work was only partly done.

## Buttons

- Show that a button is working inside the button, at the same size.
- Disable it while it works, so a second click sends nothing twice.
- Answer every click at once.
- Undo an optimistic change when the work fails.

## Forms

- Show no error before someone has used the field.
- Check a field when they leave it, and clear the error as soon as it is fixed.
- Keep what they typed when saving fails, so they can try again without typing it again.
- Use an icon and words for errors, never colour alone.

## Optimistic changes

- Change the page at once and save in the background.
- Put it back and say so when saving fails.
- Never be optimistic about deleting or paying. Those wait for the answer.

## Real data

- Show a fallback icon for a missing picture, and "Not set" for a missing value.
- Never show "NaN", "undefined", "None" or an empty label.
- Leave missing values out of sums and counts.
- Format large numbers.
- Handle very long names, labels, addresses and words without spaces.
- Nothing runs out of its box.

## Text and layout

- Cut long text with an ellipsis, or keep a label to two lines.
- Let long strings wrap.
- Keep cards the same size, and keep text from pushing other things out of place.
- Keep tables and cards working at every window width.

## Search

- Give zero results its own state, with the words searched for and a Clear search button.
- Count right: "No notes", "1 note", "2 notes".

## Accessibility

- Never show a state by colour alone. Add an icon or a word.
- Keep text readable, with enough contrast.
- Give every button and field a label a screen reader can say (`describe_*` in Blood's `ui`).

## Refresh and sync

- Keep the old data visible, faded, while it refreshes, then replace it.
- Show how sync is going.
- Name the account or section that failed to sync, and offer Reconnect or Try again.
