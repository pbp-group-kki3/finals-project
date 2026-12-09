<img src="docs/readme/header.svg" alt="SpoonFeed logo" width="128">

# SpoonFeed Mobile

Spoonfed helps users decide what to eat. Users can look up a packaged food, compare its nutrition with another product, discover a daily recipe, or plan meals around their dietary preferences. The app also includes articles about food and sustainability.

This repository contains the Flutter mobile app. The group’s Django website provides the data through a Django REST Framework API.

With the app, users can:

- 🔍 Search products and see one clear grade for each
- ⚖️ Compare two or three products side by side
- 🍽️ Plan meals around their diet, allergies and calorie goal
- ⭐ Discover a Meal of the Day and discuss it
- 📝 Read and write blog articles about sustainable food
- 👤 Keep a profile with their preferences, saved items and history

| Theme | Topic | Course | Group |
|---|---|---|---|
| Sustainable Living | Eco Mindful Living and Food Consumption | Platform-Based Programming (PBP) 2026, Final Project | KKI3 |

---

## Contents

1. [Links](#links)
2. [Team](#team)
3. [User Roles](#user-roles)
4. [Flutter–Django Integration](#integration)
5. [Modules](#modules)
6. [Running Locally](#running-locally)
7. [Team Workflow](#team-workflow)
8. [Contributors](#contributors)
9. [Team AI Disclosure](#team-ai-disclosure)
10. [Credits](#credits)

---

<a id="links"></a>
## 🔗 Links

| Resource | Link |
|---|---|
| Flutter repository · Checkpoint 1 submission | [pbp-group-kki3/finals-project](https://github.com/pbp-group-kki3/finals-project) |
| Django backend repository | [pbp-group-kki3/midterm-project](https://github.com/pbp-group-kki3/midterm-project) |
| PWS deployment · API base URL | TBD |
| Figma design | [SpoonFeed Mobile Wireframes](https://www.figma.com/design/CPywGGQPpltri1IsAXi0hK/PBP-MIDTERM-PROJECT---KKI-KELOMPOK-3?node-id=1122-10105) |
| APK · GitHub Release | [v1.0.1](https://github.com/pbp-group-kki3/finals-project/releases/tag/v1.0.1) |
| Project video | [Watch on Google Drive](https://drive.google.com/file/d/15hWDy_vV4Wg246AZg3dpvE3FhtOKtw1p/view?usp=sharing) |

---

<a id="team"></a>
## 👥 Team

Click a name to go to that member's section.

| Name | NPM | GitHub | Module |
|---|---|---|---|
| [Rebecca Love Lianov Simanjuntak](#rebecca) | 2506637110 | [beccaovels](https://github.com/beccaovels) | [Product Discovery](#product-discovery) |
| [Aryan Alexander Rinaldi](#aryan) | 2506636895 | [aryanalexander-cmyk](https://github.com/aryanalexander-cmyk) | [Food of the Day](#food-of-the-day) |
| [Muhammad Reyhan Attarizky](#reyhan) | 2506637086 | [REYHANCSUI25](https://github.com/REYHANCSUI25) | [Meal Plan](#meal-plan) |
| [Alyssa Rahma Adjani](#alyssa) | 2506558466 | [alyssasaaa](https://github.com/alyssasaaa) | [Product Comparison](#product-comparison) |
| [Qeela Mufazzal Rafif Putra E](#qeela) | 2506637104 | [qeela-mufazzal](https://github.com/qeela-mufazzal) | [Blog](#blog) |
| [Serafin Reysetyo Amantresno Grajo Pingol](#serafin) | 2506637136 | [SPingol](https://github.com/SPingol) | [Profiles & Authentication](#profiles--authentication) |

---

<a id="user-roles"></a>
## 🔐 User Roles

| Role | Access |
|---|---|
| Guest | Browse products, preview comparisons, explore featured meals, and read published articles and comments. |
| Signed-in member | Manage a profile and dietary preferences, save items and comparisons, create meal plans, and participate in comments and Blog interactions. Personal records belong to the signed-in account. |
| Article author | Publish articles and edit or delete their own articles. |
| Staff | Delete articles when moderation is needed. |

---

<a id="integration"></a>
## 🔌 Flutter–Django Integration

Flutter uses the PWS deployment URL above as the base for the API paths below. A screen sends an HTTP request, reads the JSON response, and displays the returned products, recipes, articles, or account data. For example, the Comparison screen sends a barcode for each selected product. Django returns the products in order, the comparison rows, and any barcodes it could not load.

For account features, Flutter uses `CookieRequest` to keep the Django session after login. Requests to save a comparison, edit a profile, or open a personal meal plan use that session so Django can identify the owner. Django handles persistence and retrieves food or recipe data from Open Food Facts and Spoonacular where needed.

```mermaid
flowchart LR
    F[Flutter screen] -->|HTTP + session cookie<br/>CookieRequest| D[Django REST Framework API]
    D --> DB[(Database)]
    D --> OFF[Open Food Facts]
    D --> SP[Spoonacular]
    D -->|JSON| F
```

All paths below are relative to the PWS base URL. `GET /api/health/` is the public endpoint for checking that the API is reachable.

---

<a id="modules"></a>
## 🧩 Modules

Each module lists the mobile features in scope and the Django REST Framework endpoints it uses.

<a id="product-discovery"></a>
## 🔍 Product Discovery
By [Rebecca Love Lianov Simanjuntak](#rebecca)

### Mobile Features in Scope

- Search by product name or browse popular products. Filter by grade, label, processing level, or ingredients and allergens to avoid.
- Open a product to see its SpoonFeed grade breakdown, nutrition, ingredients, and up to three better alternatives.
- Select products for side-by-side comparison. Signed-in members can also manage favorites and have viewed products recorded in their history.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/products/` | No | Search with `q` or browse popular products. Supports `grade`, `label`, `processing`, `avoid`, and `sort=grade`. |
| GET | `/api/products/<barcode>/` | No | Get product details and alternatives. Record the view when the user is signed in. |
| POST | `/api/products/<barcode>/favorite/` | Yes | Save or remove a favorite. Accepts `product_name` and returns the new `saved` state and a message. |

**Responses**

- `200` for a successful read or removal of a favorite. `201` when a new favorite is saved.
- `403` for a signed-out favorite request. `404` for an invalid or unknown barcode.
- `429` when search and detail exceed their shared limit of 60 requests per minute, or favorites exceed 30 requests per minute.
- `503` when Open Food Facts is unavailable and no cached result can be served.

**Django files** · `feat/products-api`

- Added `main/serializers.py`, `main/api_views.py`, and `main/api_urls.py`.
- Updated `midterm_project/urls.py` to register `/api/products/`.

<a id="food-of-the-day"></a>
## ⭐ Food of the Day
By [Aryan Alexander Rinaldi](#aryan)

### Mobile Features in Scope

- Browse today’s featured meal and up to six previous meals.
- Open a meal to see its recipe, nutrition, comments, and save state.
- Read comments, post a comment, and delete your own comments.
- Save a recipe snapshot, browse saved meals, or remove a bookmark.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/food-of-the-day/` | No | Get today’s featured meal and up to six previous meals. |
| GET | `/api/food-of-the-day/<meal_id>/` | No | Get recipe details, nutrition, comments, and save state. |
| GET | `/api/food-of-the-day/<meal_id>/comments/` | No | List comments for a meal. |
| POST | `/api/food-of-the-day/<meal_id>/comments/` | Yes | Post a comment using the `text` field. |
| DELETE | `/api/food-of-the-day/comments/<comment_id>/` | Yes | Delete a comment owned by the signed-in user. |
| POST | `/api/food-of-the-day/<meal_id>/save/` | Yes | Save a recipe snapshot or remove an existing bookmark. Returns the new `saved` state. |
| GET | `/api/food-of-the-day/saved/` | Yes | List the signed-in user’s saved meals and recipe snapshots. |

**Responses**

- `200` for reads, deleting a comment, or removing a bookmark. `201` when creating a comment or bookmark.
- `400` for invalid comment text. Signed-out users receive `401` when posting a comment and `403` on the other protected endpoints.
- `404` for a missing meal or a comment the user cannot delete. `429` when the same user repeats an identical comment on the same meal within ten seconds.
- If recipe data is unavailable, meal detail can still return `200` with `recipe: null` and an `error_message`.

**Django files** · `feat/meal-of-the-day-api`

- Added `food_of_the_day/serializers.py` and `food_of_the_day/api_views.py`.
- Updated `food_of_the_day/api_urls.py` with the feed, detail, comment, and bookmark routes.

<a id="meal-plan"></a>
## 🍽️ Meal Plan
By [Muhammad Reyhan Attarizky](#reyhan)

### Mobile Features in Scope

- Create a plan using a name, start date, duration of 1–14 days, diets, allergies, optional snack, and calorie goal. The form starts with the member’s profile preferences.
- Browse personal plans and open a day to see meal photos, cooking times, calories, and macronutrients.
- Replace an individual meal with a suggested recipe. Rename, edit, or delete a plan.
- Browse recipes by search term, meal type, diet, maximum calories, maximum cooking time, and the gluten-free, dairy-free, and sustainable filters.
- Open a recipe to see its ingredients, nutrition per serving, and steps.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/meal-plans/` | Yes | List the member’s meal plans. |
| POST | `/api/meal-plans/` | Yes | Create a plan using recipes selected from Spoonacular. |
| GET | `/api/meal-plans/form-options/` | Yes | Get diet and allergy choices, input limits, and profile defaults. |
| GET | `/api/meal-plans/recipes/` | Yes | Browse recipes using `q`, `meal`, `diet`, `max_calories`, `max_minutes`, `gluten_free`, `dairy_free`, `sustainable`, and `page`. |
| GET | `/api/meal-plans/recipes/<id>/` | Yes | Get one recipe with its ingredients and steps. |
| GET | `/api/meal-plans/<id>/` | Yes | Open a plan with its day-by-day meals and recipe details. |
| PUT | `/api/meal-plans/<id>/` | Yes | Update all plan settings. Recipes are selected again only when needed. |
| PATCH | `/api/meal-plans/<id>/` | Yes | Update selected settings, such as the plan name. |
| DELETE | `/api/meal-plans/<id>/` | Yes | Delete a plan. |
| GET | `/api/meal-plans/<id>/meals/<meal_id>/options/` | Yes | Get replacement recipes. Use `round` for more suggestions. |
| POST | `/api/meal-plans/<id>/meals/<meal_id>/replace/` | Yes | Replace a meal by sending the suggested `recipe_id`. |

**Responses**

- `200` for successful reads and updates, `201` after creation, and `204` after deletion.
- `400` for invalid input, with field-level messages where applicable. `403` when signed out.
- `404` when a plan or meal is missing or belongs to another member.
- `503` when an operation requires Spoonacular and the service is unavailable or its quota is exhausted. An existing plan can still open with a recipe error message.

**Django files** · `feat/meal-plan-api`, `feat/meal-plan-recipe-api`

- Added `meal_plan/serializers.py`, `meal_plan/api_views.py`, `meal_plan/api_urls.py`, and `meal_plan/test_api.py`.
- Updated `midterm_project/urls.py` to register `/api/meal-plans/`.

<a id="product-comparison"></a>
## ⚖️ Product Comparison
By [Alyssa Rahma Adjani](#alyssa)

### Mobile Features in Scope

- Compare two or three distinct products side by side as a guest or signed-in member.
- Compare SpoonFeed grades, Nutri-Scores, Green-Scores, NOVA processing groups, nutrition per 100 g/ml, labels, and allergens.
- See the best available values highlighted per row. When a product cannot be loaded, see its barcode alongside the remaining results.
- Save a named lineup with optional notes. Reopen it with current product data, rename it, edit its notes, or delete it.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/comparisons/` | No | Preview two or three products. Repeat `barcode` for each product, e.g. `?barcode=001&barcode=002`. |
| GET | `/api/comparisons/saved/` | Yes | List the member’s saved comparisons, newest first. |
| POST | `/api/comparisons/saved/` | Yes | Save `name`, an ordered list of distinct barcode strings in `barcodes`, and optional `notes`. |
| GET | `/api/comparisons/saved/<id>/` | Yes | Reopen a saved lineup with its name, notes, and current comparison rows. |
| PATCH | `/api/comparisons/saved/<id>/` | Yes | Update `name`, `notes`, or both. |
| DELETE | `/api/comparisons/saved/<id>/` | Yes | Delete a saved comparison. |

**Responses**

- `200` for previews, lists, detail, and edits. Saving the same lineup in the same order again returns the existing record with `200`.
- `201` for a new save and `204` after deletion.
- `400` for invalid input or when a product needed for a new save cannot be loaded. A preview can return `200` with missing codes in `unavailable_barcodes`.
- `403` for signed-out access to saved comparisons or a failed browser CSRF check. `404` when the record is missing or belongs to another member.

**Django files** · `feat/comparison-api`

- Added `comparison/serializers.py`, `comparison/api_views.py`, `comparison/api_urls.py`, and `comparison/test_api.py`.
- Updated `midterm_project/urls.py` to register `/api/comparisons/`.

<a id="blog"></a>
## 📝 Blog
By [Qeela Mufazzal Rafif Putra E](#qeela)

### Mobile Features in Scope

- Browse, search, and filter the published article feed.
- Read articles and their comment threads. Authors can publish and manage their own articles.
- Post a top-level comment, reply to a comment, and like comments or replies.
- Save article snapshots, reopen them, and remove them from the saved list.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/blog/articles/` | No | Browse published articles using the optional `q`, `topic`, and `mine` filters. |
| POST | `/api/blog/articles/` | Yes | Create and publish an article. |
| GET | `/api/blog/articles/<slug>/` | No | Read the full article and its nested comments. |
| PUT, PATCH | `/api/blog/articles/<slug>/` | Yes · author | Update the article. |
| DELETE | `/api/blog/articles/<slug>/` | Yes · author or staff | Delete the article. |
| POST | `/api/blog/articles/<slug>/save/` | Yes | Save an article snapshot or remove it from the member’s saved list. |
| POST | `/api/blog/articles/<slug>/comments/` | Yes | Post a top-level comment or a single-level reply on a published article. |
| POST | `/api/blog/articles/<slug>/comments/<comment_id>/like/` | Yes | Set or toggle a like on a comment or reply. |
| GET | `/api/blog/saved/` | Yes | List the member’s saved article snapshots. |
| GET | `/api/blog/saved/<pk>/` | Yes | Read a specific saved snapshot. |
| DELETE | `/api/blog/saved/<pk>/` | Yes | Delete the snapshot and clean up its cover image file. |

**Responses** · TBD  
**Django files** · TBD

<a id="profiles--authentication"></a>
## 👤 Profiles & Authentication
By [Serafin Reysetyo Amantresno Grajo Pingol](#serafin)

### Mobile Features in Scope

- Register, log in, check session status, and log out.
- View and edit profile details and dietary preferences.
- Browse saved items by category and remove individual records.
- View item history and remove history entries.

### Django REST Framework Endpoints

| Method | Path | Login required | Description |
|---|---|---|---|
| GET | `/api/auth/` | No | List authentication and profile API URLs. |
| GET, POST | `/api/auth/login/` | No | GET checks session status. POST signs in with a username and password. |
| GET, POST | `/api/auth/register/` | No | GET returns diet and allergy choices. POST creates an account and profile. |
| GET, POST | `/api/auth/logout/` | No | GET checks session status. POST signs out. |
| GET, PUT, PATCH | `/api/auth/profile/` | Yes | Read profile details, dietary preferences, and derived API tags, or update the profile. |
| GET | `/api/auth/saved/` | Yes | List saved items. Filter with `category=all`, `product`, `comparison`, `article`, or `meal`. |
| POST, DELETE | `/api/auth/saved/<item_type>/<pk>/remove/` | Yes | Remove a saved product, comparison, article, or meal by type and ID. |

**Responses**

- `200` for successful reads, login, logout, profile updates, and saved-item removal. `201` after registration.
- `400` for invalid registration or profile data, or an unknown saved-item type.
- `401` for invalid login credentials. `403` when a signed-out user requests a protected endpoint.
- `404` when a saved item is missing or belongs to another member.

**Django files** · `feat/profiles-api`

- Added `profiles/serializers.py`, `profiles/api_views.py`, and `profiles/api_urls.py`.
- Updated `midterm_project/urls.py` to register `/api/auth/`.

---

<a id="running-locally"></a>
## 💻 Running Locally

### Requirements

- Flutter SDK with a Dart version that matches `environment.sdk` in `pubspec.yaml`
- Chrome (for Flutter Web) or an Android device or emulator
- The Django backend from [pbp-group-kki3/midterm-project](https://github.com/pbp-group-kki3/midterm-project), running locally (see its README) or deployed on PWS

### Setup

```bash
# 1. Clone the repository
git clone https://github.com/pbp-group-kki3/finals-project.git
cd finals-project

# 2. Install dependencies
flutter pub get

# 3. Run the app against a local Django server (http://localhost:8000 by default)
flutter run -d chrome

# Or point it at another backend, e.g. the PWS deployment
flutter run -d chrome --dart-define=API_BASE_URL=https://your-pws-url
```

The API base URL comes from `API_BASE_URL` in `lib/core/config/api_config.dart`, which defaults to `http://localhost:8000`.

### Running the tests

```bash
flutter analyze
flutter test
```

---

<a id="team-workflow"></a>
## 🔀 Team Workflow

- One branch per feature, merged into `main` only through a pull request reviewed by a teammate.
- Each module keeps its code in its own folder under `lib/features/`. Shared code in `lib/core/` (theme, widgets, config) is only changed after checking with the team, so nobody's work gets overwritten.
- All screens use the shared tokens and components documented in [`docs/MOBILE_DESIGN_SYSTEM.md`](docs/MOBILE_DESIGN_SYSTEM.md).
- AI tools never commit, push or merge. All git work is done by the team members themselves.

---

<a id="contributors"></a>
## 🙌 Contributors

<a id="rebecca"></a>
### 🔍 Rebecca Love Lianov Simanjuntak

**Module:** [Product Discovery](#product-discovery) &nbsp;|&nbsp; **NPM:** 2506637110

<img src="docs/readme/product-discovery.gif" alt="Product Discovery in Chrome" width="640">

*Discover: search Indonesian food products or browse popular ones, narrow them with the quick chips (Halal, Grade A–B, Not ultra-processed) or the Filters & sort dialog, and see each product's SpoonFeed grade next to its Nutri-Score, Green-Score and NOVA group. Every card has a heart to save the product, "+ Compare" to add it to a comparison, and Details to open the full product page.*

### ✨ Highlights

- **Discover tab.** Search and browse share one screen. The header (title, search field, Filters & sort button and quick chips) stays on screen in every state: a loading skeleton, the results, "No products found" with a Clear filters button, and "Products unavailable" with Retry when Open Food Facts can't be reached.
- **Search that respects the API.** A search only runs when it is submitted, never on every keystroke, so the app stays inside Open Food Facts' rate limit. Clearing the field only calls the API again if a search was actually showing.
- **Filters.** Quick chips (Halal, Grade A–B, Not ultra-processed) toggle one filter each and keep the others. The Filters & sort dialog covers grade, labels, processing level, allergens to avoid and sorting by best grade. It edits a draft, so nothing changes until Apply, and closing it keeps the current results. The button shows how many filters are active.
- **Product detail.** A full page, not a pop-up, matching the Figma frame: breadcrumb back to Discover, photo, brand and barcode, tags, the four scores, how the grade is built (one bar per part of the score), nutrition, ingredients, environment data and up to three better alternatives. Values the API doesn't have are shown as "Not available" instead of being hidden.
- **Favorites.** The heart flips right away and is undone if the server refuses. A heart changed on the detail page also updates the list. Guests get a login prompt instead of an error.
- **Preferences.** Signed-in members see whether each product fits their saved diet and allergies, on the card and on the detail page.
- **Compare.** Up to three products can be picked from the list or the detail page and sent to [Product Comparison](#product-comparison). A fourth pick is refused with a message instead of silently replacing one.
- **Meal of the Day.** The banner from [Food of the Day](#food-of-the-day) sits on the Discover tab, with save and "See recipe".
- **Responsive.** Cards stack on a phone and flow into columns on a tablet, using the shared `ResponsiveGrid`.

### 🛠️ Under the hood

- **Clean layers.** Models, a `ProductService` for the Django API, a `DiscoverProvider` (`ChangeNotifier`) for state, and screens and widgets built on the shared core components in `lib/core/`, so the module looks like the rest of the app without duplicating them.
- **Only the newest answer wins.** Every request gets an ID, and only the newest one may update the screen, so a slow older search can never overwrite a newer one.
- **Offline-friendly.** The last good answer for each search is kept in memory. If a request fails, those results stay on screen with a note that they are saved results, and Retry skips the saved copy to try the server again.
- **Friendly errors.** Django REST Framework errors are mapped to clear states: `403` opens the login prompt, `404` shows "Product not found", `429` asks the user to slow down, and `503` or a dropped connection shows "Products unavailable" with Retry. Nothing crashes on a network error.
- **Defensive parsing.** Every field from the API may be missing or `null`; the models fall back to safe values or `?` instead of throwing.
- **Backend.** The Django REST Framework endpoints in the [Product Discovery](#product-discovery) section reuse the website's own search, grading and filter code, so the app and the website always agree on products and grades.

### 🤝 Beyond the module

- **Kept Open Food Facts from getting stuck.** Found and fixed a backend bug where one failed recommendation lookup marked the whole product API as down, and the "down" flag renewed itself on every request so it never cleared without restarting the server. Recommendations now use an endpoint that works on the Indonesian server, a failed lookup no longer takes search down, and the flag always expires after 90 seconds. The Django test suite for the `main` app (156 tests) passes after the fix.
- **Helped get the Profiles test suite green.** Traced nine failing tests on `feat/profiles` to two buttons that crashed without a `Material` ancestor and to tests that no longer matched the screens, and fixed them (109 tests passing across the app afterwards).

### 🤖 AI Disclosure

| Model | Used for |
|---|---|
| Claude Opus 5.5 | The Django REST Framework endpoints for Product Discovery (`main/serializers.py`, `main/api_views.py`, `main/api_urls.py`), checking them in a separate test copy of the Django project, helping build the Flutter Discover module (models, API service, provider, screens and widgets) and its tests, diagnosing and fixing the Open Food Facts "down" flag bug in the backend, fixing the failing Profiles tests, and drafting this README section |

**What was corrected or verified by hand**

- The endpoints reuse the website's existing search, grading and filter code, so the app and the website show the same products and grades. Their responses (`200`, `201`, `403`, `404`, `429`, `503`) were checked before anything was committed.
- The screens were compared with the team's Figma frames and the shared design system, and the module was run and checked in Chrome against the local Django backend. Several screens were sent back when they didn't match Figma closely enough, including the product detail page, which was rebuilt as a full page.
- Claude never pushed or merged anything and never opened a PR. It made two commits at Rebecca's explicit request (the Profiles test fixes on `feat/profiles` and the down-flag fix in the Django repository), which she reviewed before pushing. Every other commit, every push and every PR was made by Rebecca.

### 🧪 Testing

| Check | Result |
|---|---|
| `test/discover_test.dart` | **28 tests, all passing**, covering the product models, the API service, `DiscoverProvider`, the Discover and product detail screens and the Filters & sort dialog |
| Line coverage of `lib/features/main/` (`flutter test --coverage`) | **85.6%** overall. `ProductService`, `ProductFilters`, the loading and error states and the score strip are at **100%**; the filters dialog is at 98.5%, the product card at 97.3% and `DiscoverProvider` at 94.7% |
| Layout | No overflow at 360, 390 and 820 px wide (small phone, standard phone and tablet), checked by widget tests |
| Behaviour covered by tests | Missing API fields, repeated filter keys in the URL, every DRF error mapped to the right state, network errors, typing not calling the API, the filter badge, quick chips keeping other filters, the favorite rollback, the three-product compare limit, guest login prompts, the saved-results fallback and Retry skipping it |
| Live in Chrome against the local Django backend | Works: searching and browsing, quick chips and the Filters & sort dialog, product detail, saving and unsaving products, the login prompt for guests, and picking products to compare |
| Pending | Not yet tested on the deployed PWS server or on Android |

[Back to team](#team)

---

<a id="aryan"></a>
### ⭐ Aryan Alexander Rinaldi

**Module:** [Food of the Day](#food-of-the-day) &nbsp;|&nbsp; **NPM:** 2506636895

![Meal of the Day recipe detail in Chrome](docs/readme/food-of-the-day.png)

*Meal of the Day running on SpoonFeed mobile (Flutter Web in Chrome, connected to the Django REST Framework backend): today's featured recipe from Discovery, full recipe details (ingredients, nutrition, instructions), inline comments, save/bookmark sync with Profile and Discovery, and the Past Meals archive.*

### 🤖 AI Disclosure

| Tool | Used for |
|---|---|
| Google DeepMind's Antigravity coding assistant | Planning the Django REST Framework endpoints and the Flutter screens and widgets, summarising teammates' PRs and how they affect the module, drafting plans to adapt to those changes, and updating unit and widget tests |

**What was corrected or verified by hand**

- The implementation plan was reviewed side by side with the Figma frames, and the AI was told to remove leftovers from earlier versions of the mockup.
- Feature-local widgets were refactored onto the shared core components after team merges.
- Merge and SDK decisions were made by Aryan.
- The running module was inspected and verified manually in Chrome.

### 🧪 Testing

| Check | Result |
|---|---|
| Django tests (`python manage.py test food_of_the_day`) | All 57 pass |
| `flutter analyze` on the `food_of_the_day` and integration files | No issues |
| Flutter test suite | Passed before PR #12 bumped `image_picker` to `^1.2.4`, which needs Dart `^3.11.0` (Aryan's machine is on Dart 3.10.9) |
| Live in Chrome (`localhost:5173` → local Django on `:8000`) | Works: Discover's Meal of the Day banner → Food of the Day page → recipe detail (ingredients, nutrition, instructions, adding and deleting comments), Past Meals, save/unsave syncing across Discover and Food of the Day, guest login prompts, and Saved Recipes in Profile |

[Back to team](#team)

---

<a id="reyhan"></a>
### 🍽️ Muhammad Reyhan Attarizky

**Module:** [Meal Plan](#meal-plan) &nbsp;|&nbsp; **NPM:** 2506637086

<img src="docs/readme/meal-plan.png" alt="Meal Plan day view" width="320">

*Meal Plan: a plan shown day by day, with each meal's cooking time, calories and macros. Day chips jump between days, and any meal can be swapped with Replace.*

### 🤖 AI Disclosure

| Model | Used for |
|---|---|
| Claude Opus 5.5 | Building the Meal Plan Flutter module from the Figma and shared components, plus the Django API endpoints it uses; writing its tests (105 tests, 99% coverage on Meal Plan); a full click-through of the module in a browser against a local copy of the Django backend; and running the tests on teammates' PRs and flagging problems |

**What was corrected or verified by hand**

- Claude only worked on Meal Plan files and never had write access to the repository. Every commit, push and PR was made by Reyhan.
- The whole test suite was run by Reyhan in VS Code (all tests pass), and every PR review decision was his.
- One bug in its code (the day chips couldn't reach later days) was caught in the browser run and fixed before merging.

### 🧪 Testing

| Check | Result |
|---|---|
| Automated test suite (VS Code) | All tests pass, 99.7% coverage on Meal Plan |
| Click-through in Chromium against a local Django backend with sample recipe data | Works: guest view, logging in, browsing and filtering recipes, recipe details, creating, editing and deleting plans, jumping between days, and replacing meals |
| Pending | Not yet tested on the deployed server or on Android. Saving from Edit preferences and the Meal of the Day card haven't been re-tested since their APIs were merged on 9 Dec |

[Back to team](#team)

---

<a id="alyssa"></a>
### ⚖️ Alyssa Rahma Adjani

**Module:** [Product Comparison](#product-comparison) &nbsp;|&nbsp; **NPM:** 2506558466

<img src="docs/readme/comparison.jpg" alt="Compare screen with three products side by side" width="400">

*SpoonFeed's Compare screen shows product scores and nutrition information side by side, highlighting the best available value for each metric.*

### 🤖 AI Disclosure

| Model | Used for |
|---|---|
| OpenAI Codex with GPT-6.2 Astra (High reasoning) | Connecting the Flutter comparison screen to the Django API and debugging the save flow |

**What was corrected or verified by hand**

- The save error was reproduced by Alyssa in Chrome, and the exact message was shared so the cause could be investigated: the backend rejected requests coming from `localhost:7357`.
- The save form was tested by Alyssa with a comparison name and the optional notes left blank. When the save failed, the dialog stayed open with the name still filled in and the error message below the notes field.
- The “Better” highlights were checked by Alyssa row by row to see whether the app highlighted the same products as the website for each metric.
- Alyssa traced a Product Details issue in the running preview. Tapping Details showed a “Product details requested…” message at the bottom of the screen. The button was corrected to open an overlay for the selected product.
- Alyssa compared the overlay with Becca’s Discovery detail page and spotted missing content, including the product photo and score tiles. Comparison was updated to reuse Discovery’s detail layout inside the overlay.
- Alyssa caught a button alignment issue that the existing tests had missed. A screenshot showed the gray delete button extending above and below the green Details button. The background was corrected, and a regression test now checks both visible edges.
- Alyssa reviewed the overlay’s close controls and requested the removal of the duplicate Close details button at the bottom. The top-right × remains available while scrolling.


### 🧪 Testing

| Check | Result |
|---|---|
| Comparing three products in Chrome | Works: three products picked from Discovery all appear side by side in Compare. Olive oil is highlighted for the highest SpoonFeed grade, instant noodles for the highest Green-Score, and the noodles' missing Nutri-Score shows as "Not available" |
| Saving a comparison in Chrome | The app showed an error about the app address |
| Pending | A successful save and reopen of a comparison is still unconfirmed in manual testing |

[Back to team](#team)

---

<a id="qeela"></a>
### 📝 Qeela Mufazzal Rafif Putra E

**Module:** [Blog](#blog) &nbsp;|&nbsp; **NPM:** 2506637104

<img src="docs/readme/blog.png" alt="Blog page" width="480">

*The Blog module with no article created yet.*

### 🤖 AI Disclosure

| Tool | Used for |
|---|---|
| Gemini Hydrogen High, through the Antigravity extension in VS Code | Building the Blog module from the Figma mockup, connecting the Django API to the Flutter app, writing the tests, and fixing errors |

**What was corrected or verified by hand**

- The app was run and checked by Qeela to make sure the logic and the design match the mockup.

### 🧪 Testing

| Check | Result |
|---|---|
| Sync with the web version, signed out and signed in | Tested whether users can read articles, like, save and comment on articles, and create and edit articles |

[Back to team](#team)

---

<a id="serafin"></a>
### 👤 Serafin Reysetyo Amantresno Grajo Pingol

**Module:** [Profiles & Authentication](#profiles--authentication) &nbsp;|&nbsp; **NPM:** 2506637136

![Edit account page](docs/readme/profile-edit-account.png)

*Edit account lets users change their name, location, date of birth and profile picture.*

![Saved products](docs/readme/profile-saved-products.png)

*Users can view the products they saved and open their pages.*

### 🤖 AI Disclosure

| Model | Used for |
|---|---|
| Gemini Hydrogen (High) | Minor bug fixes, code comments, formatting cleanup, and translating the Figma design into code |

**What was corrected or verified by hand**

- All AI suggestions were reviewed and manually edited before they were implemented and committed.
- Given the size and complexity of the project, the AI often lost context, so gaps were filled in and complex issues were resolved by hand.

### 🧪 Testing

| Check | Result |
|---|---|
| All Profile features, locally in Chrome | Work as expected. Earlier issues came from API connection errors and minor bugs in other modules, and everything worked once those were fixed |

[Back to team](#team)

---

<a id="team-ai-disclosure"></a>
## 🤖 Team AI Disclosure

AI was used as a planning and coding assistant. Every AI suggestion was reviewed by a team member, and AI tools never committed, pushed or merged code. Each member's own use of AI, and what they checked by hand, is described in their section above.

---

<a id="credits"></a>
## 📚 Credits

- Product data from [Open Food Facts](https://world.openfoodfacts.org/), available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/).
- Recipe data from the [Spoonacular API](https://spoonacular.com/food-api).
- Built for the Platform-Based Programming (PBP) course, Faculty of Computer Science, Universitas Indonesia, 2026.
