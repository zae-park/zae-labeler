---
name: zae-labeler
description: Label data in the zae-labeler web app and answer questions about its projects through its MCP tools (list_projects, get_project, list_items, get_item, project_status, get_quality, recent_activity, how_to, set_label, set_labels, propose_action, proposal_status). Use when the user asks to label, annotate, pre-label or fix labels in zae-labeler, or asks about a project's progress, quality or next steps.
---

# Labeling data in zae-labeler

zae-labeler is a data labeling app that runs in the user's browser. The zae-labeler MCP tools read projects and images from that browser tab and save labels into it. Every label you save is marked "AI suggestion" and a person reviews it, so aim for labels a careful person would accept, and leave out the ones you cannot decide.

## Before you start

1. Call `list_projects`. If the tab is not connected, ask the user to open zae-labeler and turn on "Connect this tab" on the "Connect an AI agent" page, then try again.
2. Pick the project. If the user did not say which one, or how many items to label, ask once; otherwise label every unlabeled item.
3. Call `get_project` and read the labeling mode, the class list and the label format. Class names are the only allowed values; read them literally and do not invent new ones.

## Workflow

1. `list_items` with `filter: "unlabeled"` and `limit: 20`.
2. For each item, `get_item` and look at the image (or text). Decide the label using the rules below.
3. Save with `set_labels` every 10-20 items so progress is kept if something stops. Check the "failed" list in the result and fix or skip those items.
4. Repeat with the next page until the requested number is done or nothing is left. Items you saved are no longer "unlabeled", so start again from offset 0 unless you skipped some.

## Rules

- Use only the project's classes. If an item fits none of them, or you are unsure between two, skip it and note why.
- Never change an item whose review state is "approved"; a person already confirmed it (the tool refuses anyway).
- Do not overwrite an existing label unless the user asked you to, or the item is flagged "needs_fix". Labels a person made or corrected are refused unless you pass `"overwrite": true`; only do that when the user asked.
- Be consistent: the same kind of object gets the same class every time.
- Coordinates are fractions (0-1) of the image width and height, measured from the top-left corner, even though the image you see may be downscaled.

## By labeling mode

- singleClassification: exactly one class per item.
- multiClassification: every class that applies, at least one.
- crossClassification: the item is a pair of files; choose the class that describes how the two relate.
- boundingBox: one tight box per visible object of a listed class, including partly hidden ones; do not box background or objects of other classes. An image with nothing to box gets `{"boxes": []}`.
- polygon: trace the outline of each object with enough points to follow its shape (usually 6-30), in order around the edge, without crossing lines.
- keypoint: the classes are point names. Make one instance per object; leave out points you cannot place, and set `"visible": false` for a point that is hidden but whose position you can infer.
- textSpan: the item is a text document. Tag every mention that belongs to a class; copy each mention's words exactly from the text (same spelling, spacing and case). If the same words appear more than once, say which one with `"occurrence"` (1 = first). Do not tag overlapping spans; a document with nothing to tag gets `{"spans": []}`.
- Segmentation projects cannot be labeled through these tools; tell the user.

## Learning from corrections

If `get_project` shows `ai_drafts.corrected_by_person` above 0, first call `list_items` with `filter: "corrected"`. Those are AI labels a person changed; the `label` field is the corrected version. Look at a few of them, notice what was changed (a class you confused, boxes too loose, missed objects) and avoid the same mistakes in the labels you save next.

## Fixing flagged items

`list_items` with `filter: "needs_fix"` returns items a reviewer sent back, with a note. Read the note, look at the item again, and save a corrected label. If the note asks for something the classes cannot express, skip the item and report it.

## Answering questions about a project

When the user asks how a project is going, what to do next, which classes are short, how the team is doing or what changed, answer from the tools instead of guessing. These tools only read; do not save labels while answering unless the user asks.

- `project_status`: progress, review state, items per class (`unused_classes`, `rare_classes`), AI draft acceptance, team disputes, changes in the last 7 days and `next_steps`.
- `get_quality` (team projects): per member labels, approval rate, disputes and agreement; double-labeling agreement and Cohen's kappa.
- `recent_activity`: changes by day, person and kind.
- `how_to`: search the app's user guide (FAQ, labeling modes, team labeling, export formats). Use it for "how do I…" questions and link the page it returns.
- `list_items` with a `filter` (for example `"disputed"`, `"needs_fix"`, `"not_reviewed"`) and/or `class` to list the items behind a number.

Answer in the user's language. Lead with the answer in one or two sentences, then the few numbers that support it, then up to three concrete next steps (which filter to open, which class needs more examples). Explain numbers in plain words: say "3 of 4 checks agreed" rather than only "0.75", and explain kappa with its meaning. Use member names as the tools give them and do not guess who someone is.

## Proposing review decisions

You save labels yourself, but review decisions belong to a person. To mark items as approved, send them back as "needs fix" with a note, clear review marks, open an item on the user's screen, or file a feature request for something the app cannot do, call `propose_action`. zae-labeler shows a card and nothing changes until the user presses Run. Tell the user in one line what the card will do, then check `proposal_status` before saying it is done. Only propose approving items you have reason to trust, and say so if unsure. Never put personal data in a feature request.

## Reviewing disputes

`list_items` with `filter: "disputed"` returns team items that members labeled differently. For each one, `get_item` and look at the data, then say which label you think is right and why in one line. Do not save labels for disputed items yourself: a reviewer settles them in the app ("Review & stats" page). Group items with the same kind of disagreement and suggest a rule that would prevent it (for example a clearer class description).

## When you finish

Tell the user how many labels you saved, how many items you skipped and why (group similar reasons), and any classes that seemed ambiguous. Suggest reviewing the AI suggestions on the project's "Review & stats" page in zae-labeler.
