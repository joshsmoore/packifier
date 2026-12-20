# Fixture app spec: `fixtures/shopfront`

A small Rails 8 app with **planted** boundaries, used as exact ground truth for unit tests. Claude Code should build it from this spec (story S-002). Keep it small (about 60 to 90 Ruby files) so tests run in seconds, but realistic enough to include the traps that real monoliths have.

## Requirements

- Rails 8, SQLite, standard `rails new` layout. No packs or Packwerk configuration; it should look like an ordinary unmodularized app.
- It must boot (`bin/rails runner 'puts :ok'`) so the optional boot collector can be tested later. It doesn't need a working UI.
- Models have real associations and a `db/schema.rb`. Controllers, a few views, jobs, mailers, services and specs exist so attachment rules get exercised.
- All code is plausible but minimal: methods can be short, but references between constants must be real (method calls, associations, inheritance, includes).

## Planted domains

| Domain (expected pack) | Contents | Owned tables |
|---|---|---|
| **platform** (layer) | ApplicationRecord, ApplicationController, ApplicationJob, ApplicationMailer, `Current`, `Auditable` concern (included by models in every domain), `Money` value object used everywhere | (none) |
| **accounts** | User, Account, Membership, SessionsController, AccountsController, `Accounts::Invite` service | users, accounts, memberships |
| **catalog** | Product, Category, Variant, PriceList, Comment (see trap 6), ProductsController, `Catalog::Search` service, `BillingSettings` (see trap 1) | products, categories, variants, price_lists, comments, billing_settings |
| **ordering** | Cart, CartItem, Order, LineItem, CheckoutsController, OrdersController, `Ordering::Checkout` service | carts, cart_items, orders, line_items |
| **billing** | Invoice, Payment, Refund, `Billing::Gateway`, `Billing::ChargeOrder` service, InvoicesController | invoices, payments, refunds |
| **notifications** | OrderMailer, InvoiceMailer, `NotificationJob`, `Notifications::Dispatcher` | notification_logs |

Expected dependency direction: notifications → ordering, billing, accounts. Ordering → catalog, accounts. Billing → ordering (Order), accounts. Catalog → platform only. Accounts → platform only. Everything → platform.

## Planted traps (each one must be caught by a test)

1. **Misleading name.** `BillingSettings` sounds like billing, but it's only used by `Catalog::Search` and PriceList to compute displayed prices on every product request. Co-change and references should place it in **catalog**. This mirrors Shopify's "shop billing settings" lesson.
2. **Cycle.** `Order` has an `after_commit` that calls `Billing::ChargeOrder`, and `Invoice` reads `order.status`. That gives an ordering ⇄ billing cycle. Expected: reported as a cycle, with the `Order → Billing::ChargeOrder` reference identified as the edge to break (it's the smaller side; moving the trigger into an event or into billing removes it).
3. **God model / Zone of Pain.** `User` is referenced from every domain, is concrete and has many methods mixing concerns (some ordering and billing helpers live on it). Expected: lands in accounts, flagged as Zone of Pain (low I, low A, high Ca).
4. **Platform glue.** `Auditable` and `Money` are referenced from everywhere. Expected: detected by the platform pre-pass, not used to merge domains.
5. **Co-change-only coupling.** `Notifications::Dispatcher` has few static references to `Billing::Gateway`, but the git history shows them changing together often (webhook-driven notifications). Expected: a co-change edge appears, but the files stay in separate packs because static and data signals disagree. The report should flag it as "hidden coupling."
6. **Polymorphic association.** `Comment` (in catalog, attached to Product reviews) uses `belongs_to :commentable, polymorphic: true`, with `Order` also commentable. Expected: recorded as a polymorphic edge, flagged in evidence, not guessed.
7. **Initializer coupling.** `config/initializers/billing.rb` configures `Billing::Gateway`. Expected: the static collector picks it up (Packwerk misses this) and attributes it to billing.

## Synthetic git history

The app needs a realistic history for the history collector. Write `fixtures/build_history.rb`, a deterministic script (fixed seed, fixed author dates and committer identity) that builds the fixture repo commit by commit. Don't hand-commit, and never commit a nested `.git` into this repo.

Repo layout decision: the fixture lives in the main repo as source (`fixtures/shopfront/`), plus the history script and `expected.yml`. At test time the script generates a real git repo into `tmp/fixtures/shopfront/`, and caches it keyed on a hash of the fixture source and the script. Collectors and tests run against the generated copy, never the source folder.

- The fixture's own `Gemfile` is used only by boot-collector tests. Exclude `fixtures/` from the gemspec `files`, from RuboCop, and from the main bundle.
- If the fixture later becomes a public benchmark, publish the *generated* repo separately at that point. Until then, keep one repo so the fixture, `expected.yml` and the tests change together in one PR.

- About 150 to 250 commits spread over a simulated 3 years.
- **Most commits stay within one domain** and touch 2 to 6 files, including their specs and views (so attachment rules matter).
- About 15% of commits are cross-domain features following the expected dependency directions (for example ordering + catalog).
- Trap 5: about 12 commits touching `Notifications::Dispatcher` and `Billing::Gateway` together.
- Trap 1: `BillingSettings` changes mostly with catalog files, and never with billing files.
- **Noise to be filtered:** one "rubocop autocorrect" commit touching nearly every file, one dependency bump touching Gemfile.lock only, two merge commits, and one rename (`app/services/search.rb` → `app/services/catalog/search.rb`) that history must follow.
- Older commits (more than 2 years back) include a coupling that was later removed, to test time decay.

## Ground truth file

`fixtures/shopfront/expected.yml`:

```yaml
packs:
  platform: [app/models/application_record.rb, app/models/concerns/auditable.rb, ...]
  accounts: [...]
  catalog: [..., app/models/billing_settings.rb]
  ordering: [...]
  billing: [..., config/initializers/billing.rb]
  notifications: [...]
tables:
  billing_settings: catalog
  # ...
cycles:
  - packs: [ordering, billing]
    break_edge: { from: app/models/order.rb, to: app/services/billing/charge_order.rb }
zone_of_pain: [app/models/user.rb]
hidden_coupling:
  - [app/services/notifications/dispatcher.rb, app/services/billing/gateway.rb]
polymorphic:
  - { file: app/models/comment.rb, association: commentable }
```

## Test thresholds (initial, tighten as the tool improves)

- Adjusted Rand index between proposal and expected packs ≥ 0.8.
- Traps 1, 2, 3, 4 and 7 must pass exactly. Traps 5 and 6 must appear in the report.
- Removing the noise commits from the filter (that is, disabling filters) should measurably lower the score. This proves the filters matter.
