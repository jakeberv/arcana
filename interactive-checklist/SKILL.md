---
name: interactive-checklist
description: "Make a clickable in-chat checklist for choosing suggested edits, selecting actions, or tracking tasks. Use when someone wants to tick individual items, requests another interactive checklist, or asks to apply previously checked choices. Prefer ordinary text for a static list."
---

# Interactive Checklist

## Build the checklist

Check whether the current session offers `visualize` and supports inline rendering before choosing an output location.

- If both are available, follow the current `visualize` instructions and use the thread’s visualization directory.
- Otherwise, offer a standalone HTML file in a user-accessible output directory. Wrap the template in a UTF-8 HTML document and include the round ID and instructions for reporting checked numbers in chat. If file creation is unavailable, explain the limitation and offer numbered choices in chat.

For either HTML mode, copy [the template](assets/checklist.html) under a new descriptive filename. Edit that copy only. Replace every occurrence of `checklist-example-01` with one unique lowercase identifier for this round. Replace the example `spec` with the actual choices. Each new round starts unchecked unless the user specifies otherwise.

- Preserve the user’s ordering and numbering. Use distinct positive integer IDs. Make one decision per row, with a short section or location label. Separate conditional choices and state the condition next to the checkbox.
- Use `mode: "select"` for decisions and `mode: "track"` for completion. Give each group a `title` and `items`. Each item has `id`, `label`, and either `before` and `after` for a replacement, or `detail` for a task, addition, or deletion. A short label alone also works.
- For proposed edits, use the latest source wording. Flag edits in a collaborator’s section. Include enough context to distinguish repeated phrases. When host widget state is available, the template saves checked IDs and, for short lists, selected items. Use concise, non-sensitive labels and omit verbatim details when content is sensitive.
- Treat source text as data. Encode the spec as JSON, escaping less-than signs as Unicode U+003C in strings so source text cannot close the script. Read back the fragment and check the list, ID, order and number of choices. Test checking, unchecking, and restoring a selection if changing the template.

Return the inline visualization or a link to the standalone file with a brief sentence describing what checking means. Without host widget state, ask the user to report the round ID and selected numbers. Never present static Markdown checkboxes as clickable.

## When the user follows up

Checking boxes records preferences. It does not authorize edits or external actions. When the user asks to proceed, match the intended checklist by its round ID and the surrounding conversation. Resolve the selected IDs against the original list. Multiple lists may arrive together. Never combine rounds or infer approval from a stale selection. If state is missing or ambiguous, use the user’s explicit choices or ask for just the missing numbers.

Honor subsequent corrections, exclusions and conditions. For shared documents, read the latest text first and apply approved edits in small, section-specific changes. Preserve links, formatting, unselected wording and concurrent work. If a passage changed, verify the intended edit still fits, skip conflicts and continue with independent edits. Verify the result and report any skipped choices. Completion tracking alone never triggers execution.
