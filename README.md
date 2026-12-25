# Eight Sides

An independent UFC database: every fighter, event and title fight since 1993, current rankings, and a fighter comparison tool. https://annish322.github.io/eight-sides/

## How it works

1. `fetch.ps1` downloads the sources into `cache/`.
2. `data.ps1` reads them, works out the statistics and checks the result.
3. `build.ps1` writes one HTML page per fighter and event to `_site/` and checks every internal link.

`.github/workflows/update.yml` runs all three daily and publishes the result. If a source is down or a check fails, the run stops and the published site stays as it was.

To build it yourself, run `./fetch.ps1` then `./build.ps1` in PowerShell 5.1 or 7, and serve `_site/` with any web server.

Other files: `pages/` holds hand-written page text, `bios.json` the notes on how some fighters reached the UFC, `site.css` and `app.js` the look and behaviour, `config.js` the payment link and price for company access, and `company-data.js` the company reports (encrypted; the code is not stored here).

## Sources and limits

No credentials or API keys are needed.

| Source | Used for | Limits |
| --- | --- | --- |
| [scrape_ufc_stats](https://github.com/Greco1899/scrape_ufc_stats) (GPL-3.0) | Bouts, results, strike and grappling statistics | Run by a volunteer. Usually updated within days of an event. |
| Wikipedia API (CC BY-SA 4.0) | Rankings, champions, schedule, cards, roster, career records, page views | Edited by volunteers. Page layouts can change, which stops the build until `data.ps1` is adjusted. |
| Wikimedia Commons | Portraits, with credits | Under half of current fighters have a freely licensed photo. |

GitHub pauses scheduled runs in a repository after 60 days without a commit. Re-enable the workflow in the Actions tab if that happens.

This site is not affiliated with or endorsed by the UFC. Photos keep their own licences.