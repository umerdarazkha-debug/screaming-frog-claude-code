# Screaming Frog + Claude Code

Connect Screaming Frog to Claude Code, then ask your crawl questions in plain English.

"Which pages have no meta description?" "Where do the 404s come from?" "Which blog posts get no internal links?" Claude runs the export, reads the rows and gives you the answer, with the URLs.

This is a working setup for technical SEO audits on large sites, with the fixes the official docs don't cover.

**What's inside**

- [Setup in 5 steps](#setup-in-5-steps): about 15 minutes
- [Common problems and fixes](#common-problems-and-fixes): the part the docs don't cover
- [PROMPTS.md](PROMPTS.md): 10 prompts that turn a crawl into an audit
- [recrawl-failed.sh](recrawl-failed.sh): re-crawl only the pages a long crawl dropped

---

## Which connector?

Screaming Frog has two ways to talk to Claude.

| | Official MCP (built into SEO Spider 24+) | Community MCP ([bzsasson/screaming-frog-mcp](https://github.com/bzsasson/screaming-frog-mcp)) |
|---|---|---|
| Runs | Inside the Screaming Frog app | Headless, app closed |
| Best for | Live, interactive sessions in Claude Desktop | Claude Code, saved crawls, scheduled audits |
| Tools | About 29, incl. screenshots and a Node script runner | 9, read and export only |
| Big exports | Whole export comes back into the chat | Returns only the rows you filter for |

This guide uses the **community MCP**. It works with the app closed, it never dumps a 100,000-row export into the chat, and it can't run code on your machine. If you prefer the official one, Screaming Frog's setup docs are [here](https://www.screamingfrog.co.uk/seo-spider/user-guide/configuration/#mcp-server).

**You need:** Screaming Frog SEO Spider with a paid licence (headless crawling and saved crawls need one; the free version stops at 500 URLs), [Claude Code](https://claude.com/claude-code), [uv](https://docs.astral.sh/uv/), and at least 5 GB of free disk (see problem 6).

---

## Setup in 5 steps

### 1. Install the server

```bash
uv tool install screaming-frog-mcp
```

Use `uv tool install`, not `uvx`. With `uvx` the server downloads its packages every time Claude starts it, and on a cold cache that can take longer than Claude's 60-second startup limit.

Check where it landed:

```bash
which screaming-frog-mcp
```

On a Mac this is usually `~/.local/bin/screaming-frog-mcp`.

### 2. Find your Screaming Frog launcher

| OS | Path |
|---|---|
| macOS | `/Applications/Screaming Frog SEO Spider.app/Contents/MacOS/ScreamingFrogSEOSpiderLauncher` |
| Windows | `C:\Program Files (x86)\Screaming Frog SEO Spider\ScreamingFrogSEOSpiderCli.exe` |
| Linux | `/usr/bin/screamingfrogseospider` |

On a Mac, look in `/Applications` first. If you have more than one version installed, the app name may include the version number (for example `Screaming Frog SEO Spider 24.0.app`). Point at the newest one.

### 3. Add it to Claude Code

```bash
claude mcp add screaming-frog -s user -e SF_CLI_PATH="/Applications/Screaming Frog SEO Spider.app/Contents/MacOS/ScreamingFrogSEOSpiderLauncher" -- "$HOME/.local/bin/screaming-frog-mcp"
```

`-s user` makes it available in every project, not just the current folder. Use full paths: apps don't always see your terminal's PATH.

### 4. Check it works

Restart Claude Code and ask:

> Is Screaming Frog installed and licensed?

Claude calls `sf_check` and tells you the version and licence status. If it says the app is running, quit Screaming Frog and ask again (see problem 1).

### 5. Crawl, then ask

The flow that works best:

1. Crawl the site in the Screaming Frog app with your usual settings, then **File > Save**.
2. **Quit the app.**
3. In Claude Code: "List my saved crawls", then start asking questions. [PROMPTS.md](PROMPTS.md) has 10 to start with.

You can also ask Claude to crawl ("Crawl https://example.com"), which uses default settings unless you give it a saved config (see problem 3).

---

## Common problems and fixes

**1. "GUI is already running" or exports come back empty.**
Screaming Frog's crawl database only lets one program in at a time. If the app is open, the server can't read anything, and exports can come back with headers and no rows. Quit the app (fully, not just the window) and ask again.

**2. A long crawl fails halfway with "DNS lookup failed" or "Connection refused".**
On a full-speed crawl of a large site, the network (or the site's firewall) can start refusing requests after a few minutes. The fix is to slow down: 5 URLs per second. Save that as a config file (next point) and crawl with it. Also stop your computer from sleeping during the crawl.

**3. How to give Claude your own crawl settings.**
Set things up in the app (for example **Configuration > Speed > Max URI/s = 5**, subdomains on, JavaScript rendering), then save the config with **File > Configuration > Save As**. Put the `.seospiderconfig` file in:

```
~/.config/sf-mcp/configs/
```

The server only loads config files from that folder. Then ask: "Crawl https://example.com with the config slow-5rps."

**4. Even a slow crawl drops some pages.**
On a crawl that runs for hours, some pages come back with status 0 (no response) or 429 (rate limited). They look broken in the audit, but most of them are fine. [recrawl-failed.sh](recrawl-failed.sh) takes your `internal_all.csv`, picks out the status 0, 429 and 5xx pages, and crawls only those again:

```bash
sh recrawl-failed.sh path/to/internal_all.csv ./recrawl
```

Whatever still fails after that is really broken.

**5. Crawls of several hours die when the chat ends.**
A crawl started through the MCP lives inside that Claude session. For crawls longer than an hour, ask Claude to run the Screaming Frog command line in the background instead, for example:

```bash
"$SF_CLI_PATH" --headless --crawl https://example.com --config ~/.config/sf-mcp/configs/slow-5rps.seospiderconfig --save-crawl --output-folder ~/crawls/example --export-tabs "Internal:All"
```

The output folder must exist before you start, or Screaming Frog stops with a FATAL error.

**6. "SeoSpider failed to start: Disk usage too high".**
Screaming Frog won't start a crawl with less than 5 GB of free disk. It says so only in its log file, not on screen. Free some space and try again. Saved crawls take room too: ask Claude "How much space are my crawls using?" (the `storage_summary` tool) and delete the ones you don't need.

**7. The sitemap export doesn't tell you what's in the sitemap.**
The `Sitemaps:All` export can list every crawled URL, not just the URLs in the sitemap. To compare the sitemap with the crawl, have Claude fetch `/sitemap.xml` directly and compare the two lists.

**8. Big exports time out.**
An "All Inlinks" export of a large site can be hundreds of thousands of rows. Add `-e SF_EXPORT_TIMEOUT_SECONDS=900` to the `claude mcp add` command, or export fewer tabs at once. Exported CSVs are deleted after 1 hour by default; for a long audit session, also set `SF_EXPORT_TTL_SECONDS=14400`.

**9. Install fails on an older Intel Mac.**
If `uv tool install` fails while building `cryptography`, tell uv to use a prebuilt version:

```bash
uv tool install screaming-frog-mcp --no-build-package cryptography
```

**10. The server starts, then crashes on import.**
Older versions of the server (0.4.1 and earlier) break with version 2 of the `mcp` package. Version 0.4.4 pins the right version itself, so upgrade: `uv tool upgrade screaming-frog-mcp`. If you must stay on an old version, install it with `--with "mcp>=1.26,<2"`.

---

## Credits

- The MCP server is [screaming-frog-mcp](https://github.com/bzsasson/screaming-frog-mcp) by Boaz Sasson (MIT). This repo is a setup guide and some extras around it; it doesn't include or change the server.
- Screaming Frog SEO Spider is a product of Screaming Frog Ltd. This guide isn't affiliated with them.

## Who made this

Built by [Umer Daraz Khan](https://umerdarazkha-debug.github.io/), an SEO and AI search consultant. If you'd like me to check how ChatGPT, Gemini, Perplexity and Google AI Overviews describe your business, see the [AI Search Visibility Audit](https://umerdarazkha-debug.github.io/#audit).

## License

MIT. Use it, change it, share it.
