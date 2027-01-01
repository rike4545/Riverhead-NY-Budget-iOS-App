# Riverhead NY Budget App

**The Town of Riverhead's budgets, taxes, payroll and Town Board decisions, on
your iPhone or iPad, with links back to the records.**

An independent, unofficial app for residents of the Town of Riverhead, New York,
built from the Town's own records and New York State's open data.

**[Get it on the App Store](https://apps.apple.com/us/app/riverhead-ny-budget-app/id6751372951)**

This page describes the code in this repository, which can be ahead of the
version on the App Store.

- **On the web:** [Riverhead Budget Live](https://rike4545.github.io/Riverhead-NY-Budget-Web-App/)
  covers the same records in any browser. The app takes its shared data from
  [that repository](https://github.com/rike4545/Riverhead-NY-Budget-Web-App).
- **On Android:** a native app is being built in
  [its own repository](https://github.com/rike4545/Riverhead-NY-Budget-Android-App)
  and is not published yet.

## What it helps you do

- See where the Town's money comes from and where it goes
- Estimate the Town's part of your property-tax bill
- Follow savings, borrowing and what they mean for the next budget
- Look up what Town employees are paid, and how pay and overtime have changed
- See how each Town Board member voted, and what a vote costs
- See who funds Town Board campaigns
- Check contracts that skipped the usual bidding
- Prepare questions, with their sources, before a public hearing

It does not replace any official Town channel, and it gives no legal, financial
or emergency advice. See [Important disclaimer](#important-disclaimer).

---

## The five tabs

### Home
- The Town's outline with its preserved farmland in green, and a search of the
  Town's records.
- Two cards: the Town tax on a typical home at the adopted 2027 rates and where
  it goes, and the latest from Town Hall: the last votes on record and the next
  Board meeting.
- Nine topics, in the website's order and colours: Taxes, 2027 budget, Finances,
  Spending, Pay and staff, Town Board, Land and projects, Elections, and Help.
  **All topics** lists and searches every page.
- **Start with your goal:** the 2027 budget, your tax bill, where the money goes,
  what the budget words mean, and what to ask at a meeting.
- Shortcuts to the oversight and budget tools below, Town services (Channel 22,
  news and events, departments, Town Hall's contacts and code complaints), and
  the Town's own website.

### Budget
The buttons along the top open its main sections. A switch in the toolbar changes
between a plain **Resident** view and a more detailed **Expert** one.

- **Summary** leads with the 2027 budget the Town Board adopted on November 17,
  2026. **My Taxes**, **By the Numbers**, **Reserves** and **Projects & Debt**
  follow.
- **All Tools** holds the rest, in three groups:
  - *This app's 2027 model (made before adoption):* a budget message, an early
    retirement model, a whiteboard of 2027 pressures, a lab and a simulator for
    trying your own choices, and a list of possible spending cuts to switch on
    and off. They are this app's own planning case, not Town figures.
  - *Evidence and detail:* what changed line by line from 2026, every account in
    the 2027 Budget Supplement, unusual lines, payroll, and a glossary.
  - *Public review:* questions for a hearing, projects and debt, fund balance,
    tax impact, the budget regrouped by the services the Town performs, and the
    Community Preservation Fund.

### Civic
The **Civic Command Center** starts from what you want to do: hold officials
accountable, understand the budget, review the Town Square project, prepare for a
meeting, or check a public claim. It has its own search, favorites and recently
viewed tools.

### Tools
- **Officials & Accountability:** Town Board Scorecard, Campaign Donation Ethics,
  Candidate Watch, the candidates' proposals weighed for cost and benefit, how
  the Board was elected, Town Board votes, Procurement Watch, Employee Pay Lookup
  (the same list as Payroll's: each person's yearly totals, and their jobs and kinds
  of pay on request) and Workforce by Title.
- **Budget Watching:** Program Budget, Budget Explainers, Budget Policy Insights,
  Contract Cost Increases, Contract Cost Estimator, Department Spending Forecast
  and Snow Removal Overtime.
- **Maps & Projects:** Capital Projects Map, with the downtown Town Square on it
  and the website's pages on what the Town has spent.
- **Town Information:** Town Departments, Channel 22, Cost of Living Guide, Public
  Speech & Legal Risk, and Efficiency Analysis, a worksheet for your own ideas.
- **Broadband Tracker:** a list of broadband problems you keep on your own device.

The grades on the scorecard are the app's own, not an official rating. You can
change the weights and keep your own grades and notes.

### More
Search, Ask AI, news and events, the Town Code, and further views such as Overtime
& Staffing, Separation Pay, Police Pay Steps, Credit Rating, Roads Dashboard,
Officials & Pensions, Town Salary Comparison and Retirement Waivers. It also links
to the Town's own pages for payments, records, departments and tax rates.

*Savings & Offers* is labelled for what it is: referral and partner links chosen by
the developer, who may earn a credit or commission. They are not Town services.

---

## The website's pages, in the app

**All topics** has all 115 entries in the website's menu (December 31, 2026),
sorted the same way. Seventeen open as native screens. Most of those read the
website's own published data, and show the web page if they can't:

| Topic | Native screens |
| --- | --- |
| Taxes | Your property taxes, Property-tax cap |
| Finances | Budget by fund, General Fund, Compare budgets |
| Spending | Spending by service, Road spending, Unusual spending patterns |
| Pay and staff | Employee pay and overtime, Pay and inflation, Elected officials and pensions, Town jobs and staffing |
| Town Board | Board votes, Elected officials and their terms |
| Elections | Board election results, 2026 candidates |
| Outside the topics | Search all records |

The rest open in the app's own web view. A check compares the list with the
website's menu on every pull request; [PARITY.md](PARITY.md) explains how.

---

## What's new

### December 2026
- **Employee pay starts with yearly totals.** Each list has a name and what the Town paid
  that person each year. "See details" opens their jobs, their full Town service and what
  the pay was made of. Payroll file numbers are gone, and so are two older lookups of 2018
  to 2023 pay, which showed them. The same list, now through 2025, opens in their place.
- **Workforce Analytics** is worked out from the payroll records, through 2025. It had said
  the Town paid $58.4 million in 2018 and $67.7 million in 2023, twice what the reports add
  up to, and counted 802 people in 2023, when the Town paid 566.
- **People who never left** no longer count as leaving. The reports write some names two
  ways, such as with a new surname. Separation Pay looks at 235 departures, not 260, and no
  longer says police overtime falls at the end of a career: three officers are too few to tell.
- **Pay and Inflation** replaces Purchasing Power. It sets every salary beside what the
  same job paid in 2019, in today's dollars, and says which jobs buy less now and whether
  the Town is saving money by it. The old screen measured from the January 2018 list,
  which still had police at 2015 pay, so it made police pay look level with prices.
  It also has the raises proposed for 2027, each salary by the hour, to four decimals as
  the Town prints a rate, and every step of the civilian and police pay scales.
- **The $2,550 on top of police pay** is explained: it is the pay for wearing body cameras.
- **Words you can read, and controls that speak.** Every colour used for words now
  has at least 4.5 to 1 contrast in light and dark mode. Each slider tells VoiceOver
  its name and amount, section titles are headings, and a button that shows a choice
  says when it is picked. See [Working for everyone](#working-for-everyone).
- **Nine more website pages** in All topics: the WoodSpring Suites rezoning, a
  three-year outlook for the Town budget, Social Security and Riverhead, seven
  years of capital spending, vacant homes in Riverhead, whether the Town's website is
  accessible, the accessibility of our own, the National Weather Service's warnings
  and forecast for Riverhead, the roads that could flash flood, and what the Town
  spent each year. Pages from the website have its "Adjust for inflation" button.
- **The website's look and its nine topics.** Home now opens with the Town itself,
  your Town tax and the latest from Town Hall. Cards are flat, and each topic has
  its colour.
- **Terms of office.** Town History, the scorecard, the pensions page and the
  election screens all read each official's term from one shared file, with its
  sources.
- **The scorecard's campaign figures, corrected.** A loan counts as what the latest
  report says is still owed. Former members' cards use their real committees. The
  contribution limits are the County's for 2026, and a donor is called family only
  when the filing says so.
- **The November 3 Supervisor result** is on the election screens, marked
  unofficial until Suffolk County certifies the count.
- **Search** says what you can type and, if it can't load, why, with a way to try
  again.
- **Easier to read and use.** More text grows with your iPhone's text size, and
  animations stop when Reduce Motion is on.
- **Ads and analytics.** The app now shows Google ads and uses Google
  Analytics for Firebase. See [below](#ads-analytics-and-your-data).

### November 2026
- **The adopted 2027 budget** leads the Budget tab. The app's own models from
  before the vote are still there, labelled as such.
- **Police contracts for 2027 to 2030,** approved on November 17, explained in
  dollars.
- **Purchasing Power** sets each Town salary against inflation, and another view
  compares the same job in Southampton and Southold.
- **The 2025 audit's figures** replace the Town's own unaudited report.

---

## Working for everyone

The app aims for WCAG 2.1 AA, the standard a
[federal rule](https://www.ada.gov/resources/2024-03-08-web-rule/) sets for state and
local government websites and apps. It is not a government app, so the rule does not
bind it. Text grows with your iPhone's text size, movement stops when Reduce Motion is
on, and the app turns with the phone. `ReadableColorsTests` measures every colour used
for words, in both modes. No one has gone through the app with VoiceOver yet, and that
is the test that counts. If something doesn't work for you, tell us from
[the support page](https://rb98.xyz/index.html#support), with a short form or an email.
The app links to it in Settings, under Accessibility, and on More.

---

## Ads, analytics and your data

- **Two kinds of ad.** A Google banner, 320 by 50 points, sits at the bottom of each tab's
  first screen. The screens you open from there, and web pages, carry none. There
  are no full-screen ads. Home also has one ad card, marked "Ad", between its
  sections.
- **Consent first.** Before asking for an ad, the app runs Google's consent form
  where the law requires one, then iOS's tracking prompt.
- **Analytics.** Google Analytics for Firebase counts which screens are used, with
  no account or name attached. Neither it nor the ads use your device's
  advertising identifier unless you allow tracking.
- **What stays on your device:** the property values you enter, your scorecard
  grades and saved filings.
- **Ask AI** answers from the app's own figures. If you add your own OpenAI key,
  your questions go to OpenAI, and the key is kept in this device's Keychain.

---

## Important disclaimer

This app is not produced by, affiliated with, or endorsed by the Town of
Riverhead, its officials, or its departments. It does not replace any
official Town communication channel and does not provide legal, financial,
or emergency advice. It cannot guarantee that source data is accurate,
complete, current, or interpreted the same way an official agency would
interpret it.

This app is not endorsed by, financed by, affiliated with, or produced on
behalf of any political campaign, candidate, political party, political
action committee, or elected official. It is an independent, community-built
civic tool. No candidate or campaign has paid for, directed, or approved any
content in this app.

For official information, always rely on the original agency source or
direct contact with the responsible government office —
[townofriverheadny.gov](https://www.townofriverheadny.gov).

---

## Data sources

- **The Town of Riverhead's financial reports**
  (https://www.townofriverheadny.gov/206/Financial-Reports): adopted budgets,
  Budget Supplements, annual financial reports and audited statements, and its
  payroll reports.
- **Town Board minutes and agenda packets** from the Town's meeting portal, as the
  website reads them.
- **New York State Board of Elections** campaign-finance filings, read live from
  data.ny.gov.

The website's pipeline builds the shared files once, and a daily job copies them
here (`.github/workflows/sync-web-data.yml`). The website is the source of truth:
where a figure here disagrees with it, the website is right. Don't edit the synced
files by hand; `shared-data/manifest.json` in the
[website's repository](https://github.com/rike4545/Riverhead-NY-Budget-Web-App)
lists them.

---

## Technology

- SwiftUI for iPhone and iPad, iOS 26.0 and later. The project builds in Swift 5
  language mode; most source files are written to Swift 6 conventions.
- `@Observable` and `ObservableObject` stores passed through the environment.
- Two Google SDKs: Google Mobile Ads and Google Analytics for Firebase.
- Budget, payroll and meeting data bundled with the app as JSON, CSV and PDF, so
  much of it works without a connection.

### Build and test it

You need a Mac with Xcode 26 or later. Then:

```bash
make compile   # the app and both test bundles, no simulator: run before committing
make check     # compile, then the unit tests on a simulator
make ui        # the UI tests (slow)
make drift     # the website's live data against the Swift decoders (needs only Node)
```

Analytics stays off unless you add your own `GoogleService-Info.plist`, which is
not in this repository. Debug builds show Google's test banner.

GitHub builds the app and runs the unit tests on every pull request that is ready
for review and changes more than documents (`ios.yml`). It checks the website's
live data against the app's decoders on every pull request and once a day
(`parity-drift.yml`).

---

## Repository layout

```text
Riverhead NY Budget App/          The app: SwiftUI views, models, stores and bundled data
Riverhead NY Budget AppTests/     Unit tests
Riverhead NY Budget AppUITests/   UI tests
.github/                          Workflows, and the scripts they share with the Makefile
.claude/                          Agents and skills for Claude Code
PARITY.md                         How the app keeps up with the website's pages
CLAUDE.md                         Working rules for Claude Code in this repository
CONTEXT.md                        Where the work stands, for whoever picks it up next
docs/                             Notes on adopting iOS 27, and source files kept out of the app
web/                              An early sketch of the website, not used
output/, tmp/, *.csv, *.md        Working files from earlier analysis, not in the app
```

---

## License

This project is licensed under the [Creative Commons Attribution 4.0
International license](https://creativecommons.org/licenses/by/4.0/) (CC BY 4.0).
You may share and adapt it if you give credit, link to the license and say what
you changed. [LICENSE](LICENSE) has the full text. Third-party files keep their
own licenses.
