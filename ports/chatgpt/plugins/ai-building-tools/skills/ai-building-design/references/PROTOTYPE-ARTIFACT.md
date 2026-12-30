# Publishing a prototype as an artifact

Read by `prototype` Step 5b.

The HTML file is the source and the artifact is how other people open it, so **a level 1 or 2 build
produces both, without being asked**: a stakeholder should get a link, not a file to double-click.
Skip it only when the user says not to, or when the project's profile bars hosting the content
(confirm the prototype holds synthetic data only before publishing; publishing sends it to a hosted
service). A level 3 build is a component in a dev server, not a page, so it gets no artifact, and the
report says so.

- **An unattended session cannot publish.** In a `sprint`-dispatched `claude -p` stage the Artifact
  tool's upload asks for an approval nobody can give, so the publish ends refused on every driven
  run. There the repo file is the deliverable: record the refusal at the top of
  `field-reference.md` where the URL would go, and report the publish as owed.
- Call the Artifact tool's `quickstart` first (`intent: "other"`), then publish a **copy derived from
  the repo file**, never the repo file edited for the host. The copy is the same page minus what the
  host refuses: the tool wraps the page in its own document, so drop `<!DOCTYPE>`, `<html>`, `<head>`
  and `<body>` tags, keep the head's `<title>`, `<style>` and `<link>`s at the top, and restore any
  class the page needs on `<html>` or `<body>` with one small inline script. The viewer blocks the
  print dialog, downloads and `alert`/`confirm`: keep such a control and say beside it that it works
  only in the file (the host-limit rule above).
- Level 1 publishes the flow with the wireframe notes as one page, the diagram in a
  `<pre class="mermaid">` block; the viewer renders mermaid itself.
- Pass a short `description` and `icon`. The artifact is **private when published**, and the Artifact
  tool cannot change who may open it: that is the page's Share menu. So set it only as far as the
  tool allows, and **end the report with one line asking the user to set Share to their organization**
  (or to the people who need it). Never say the link is open to anyone until a read of the artifact
  shows it.
- Put the artifact's URL at the top of `field-reference.md` (levels 2 and 3) so the next session
  republishes to the same link. **Every later change to the HTML file republishes the derived copy to
  that URL**, in the same change, so the two never disagree.

