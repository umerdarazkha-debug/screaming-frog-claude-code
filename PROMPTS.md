# 10 prompts that turn a crawl into an audit

Crawl the site, save it, quit Screaming Frog, then paste these into Claude Code one at a time. Swap `example.com` for your site.

Each prompt says what to export and what to give back, so Claude doesn't read 50,000 rows into the chat when it only needs a count.

---

**1. The health check**

> List my saved crawls. Load the latest crawl of example.com and give me a one-screen summary: total URLs, status codes (counts only), indexable vs non-indexable, and the 5 biggest problems by number of pages affected.

**2. Broken pages and where they come from**

> Export Response Codes and All Inlinks. List every 4xx and 5xx URL, how many internal links point to it, and the top 3 pages linking to it. Sort by number of inlinks, highest first.

Fix the pages with the most links first. Those are the ones users and Google hit most.

**3. Redirect chains**

> Find every internal link that goes through a redirect. Group them by the page that holds the link and tell me the final URL each one should point to.

That's a ready-made to-do list for whoever edits the pages.

**4. Titles and meta descriptions**

> Export Page Titles and Meta Description. For indexable pages only, count the missing, duplicate, too long (over 60 characters / 155 characters) and too short ones. Then list the 20 most important pages with a problem, judged by internal links.

**5. Duplicate and thin content**

> Find indexable pages with fewer than 300 words and pages with duplicate H1s. Show the URL, word count and H1. Leave out tag, author and pagination pages.

**6. Orphans and weak pages**

> Which indexable pages have 0 or 1 internal links pointing at them? Group them by folder (/blog/, /features/ and so on) and tell me which folder has the biggest problem.

**7. Internal links that matter**

> For each page in /blog/, count the internal links it gets from other blog posts' body text (not the nav, footer or sidebar). List the 20 posts with the fewest, and for each one suggest 3 existing posts that should link to it, based on the titles.

**8. Indexability mismatches**

> Find pages that are in the sitemap but are noindex, canonicalised elsewhere, redirected or 404. Fetch /sitemap.xml directly for the sitemap list; don't rely on the Sitemaps export.

**9. Images**

> Export Images. Count images over 100 KB and images missing alt text. List the 10 heaviest images with the page they're on.

**10. The report**

> Turn everything we found into an audit: one table per issue with the issue, pages affected, why it matters (one line), who fixes it (developer, writer or SEO) and the exact fix. Order by impact. Save it as audit.md.

---

**Tips**

- Ask for counts first, rows second. "How many?" is fast and cheap; "show me all of them" fills the chat.
- If an answer looks wrong, ask Claude which export and columns it used. Screaming Frog has several similar tabs.
- After you fix things, crawl again and ask: "Compare this crawl with the previous one. What got fixed, what's new?"
