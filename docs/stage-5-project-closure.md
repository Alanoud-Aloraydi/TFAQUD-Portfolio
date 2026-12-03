# Stage 5: Project Closure

TFAQUD v1.0 is delivered. The API runs on Render, iPhone testers install the app from TestFlight, and CI builds a signed Android App Bundle for Google Play internal testing. This report gives our results, the lessons we learned, and the highlights of our team retrospective.

## 1. Results Summary

### 1.1 MVP Core Functionalities

| Area | What v1.0 does |
|---|---|
| Sign-in and care circles | Users sign in with their phone number and an SMS code. Each patient has one care circle, created with the patient's approval. Members join by invitation, and the circle leader decides which areas each member may edit. Users switch between their circles. |
| Care plan | Medications with doses, times, and days. Blood pressure and glucose plans with target ranges. Appointments with an optional companion. Dose changes and stopped medications keep their history. |
| Daily care | «Today» groups the day's tasks by prayer period. Members record a dose as taken, skipped with a reason, or taken at another time, and they can add a reading at any time. |
| Reminders and follow-up | Each member's phone receives the reminder with their own name. The server checks for missed tasks every minute and alerts the managers and the patient. Needs Attention lists what is still open. |
| Simplified Mode | Patients who need help see one task at a time with large buttons, and a full-screen reminder when a dose is due. |
| Medical information | Medical profile, an Emergency Card in Arabic and English, a Care Record PDF, and visit sheets with a voice note. |

### 1.2 Results Against the Project Charter

The [Project Charter](stage-2-project-charter.md) set three objectives for November 21, 2026, and an app for iOS and Android.

| Charter target | Result | Status |
|---|---|---|
| An app for iOS and Android | iOS 1.0.0 is on TestFlight (builds 466743 and 466572). The first Android build for Google Play internal testing was merged on November 25 ([PR #69](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/69)). | Met for iOS. Android followed 4 days late. |
| Objective 1: medications, appointments, and health measurements can be added with a schedule and recorded | All three can be added with a schedule and recorded. They were delivered between October 27 and November 7 and passed our device testing ([TFQD-55](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-55)). | Met |
| Objective 2: every scheduled item produces a reminder, and a missed task notifies the configured recipients in order | Every dose, reading, and appointment produces a reminder. A missed task alerts all managers and the patient at the same time, within a minute. There is no configured order of recipients. | Partly met |
| Objective 3: every action is refused for a role that is not allowed to perform it | Every circle endpoint checks the user's role and allowed areas through one decorator, `require_circle_role`, and answers 403 otherwise. Back-end tests cover each role and access from other accounts. | Met |

**Scope changes.** During development, we changed or postponed some features from our [original user stories](stage-3-technical-documentation.md#11-prioritized-user-stories):

- Escalation of a missed task, one recipient after another, became one alert to the whole circle.
- Task assignment with accept or decline became edit permissions per area for each member.
- Medication supply tracking, task handover, medical report images, and in-app help are not part of v1.0.

### 1.3 Key Metrics

| Metric | Result |
|---|---|
| Jira | 106 tickets, 100 done, including all 24 user stories in the [backlog](https://holbertonstudents-team-f4bzu0ub.atlassian.net/jira/software/projects/TFQD/boards/3/backlog). Six bug tickets, TFQD-101 to TFQD-106, are still open, although their fixes are merged. |
| Automated tests | 2,372 tests passed in CI: 1,095 back-end tests, including PostgreSQL integration tests, and 1,277 Flutter tests ([CI run](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44923578109)) |
| API | 85 REST endpoints under `/api/v1` |
| Source control | 421 commits and 79 merged pull requests on `main` (December 3, 2026) |
| Schedule | 9 of 16 work packages met their sprint deadline. From Sprint 3 on, every work package was on time ([Stage 4](stage-4-mvp-development-and-execution.md#work-packages-owners-and-deadlines)). |
| User feedback | We tested on our own iPhones with two accounts. We have not yet collected structured feedback from outside users. |

## 2. Lessons Learned

### 2.1 What Went Well

- **Weekly in-person sessions.** Every Tuesday, we planned the sprint, reviewed pull requests, and tested on our phones together for three hours or more. Problems came up within a week, not at the end.
- **Required checks before a merge.** From November 9, a change could not reach `main` unless the App and Backend checks passed. `main` stayed ready to release, and one word in a commit message sent a build to TestFlight.
- **One permission check.** Every circle endpoint uses the same decorator. Objective 3 was easy to test because the rule lives in one place.
- **Recovering the schedule.** After a slow start, we began Sprint 3 and 4 work early. Every work package from Sprint 3 on met its deadline.

### 2.2 Challenges and How We Addressed Them

| Challenge | What we did |
|---|---|
| Our Project Manager left the team on October 19, the second day of Sprint 1. | Alanoud took over the role, and we divided Lama's tasks. Sprints 1 and 2 ended two to three days late, and we caught up in Sprint 3. |
| We learned Flutter while building, and our first milestones slipped. | We agreed on shared code conventions and added format and analysis checks to CI. |
| Some iPhone reminders did not arrive, and OneSignal refused our missed-dose pushes. | We now send time-sensitive pushes with a local reminder as a backup, and the server checks for missed tasks every minute. |
| Two database migrations failed on Render ([TFQD-103](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-103), [TFQD-104](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-104)). | We fixed both, and we now back up the database before every upgrade. |
| Device testing found that skipping circle setup could block joining in Simplified Mode ([TFQD-101](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-101)). | We changed onboarding before v1.0.0 so users choose their mode. |

### 2.3 What We Will Do Differently

- Test on Android phones from the first sprint, not only before the release.
- Run a usability test with real families before the release, especially for Simplified Mode.
- Record every pull request approval in GitHub, and close each Jira ticket when its fix is merged.
- Keep demo videos and other large files out of the code repository.
- Leave buffer time in Sprint 0 for setup work such as CI and hosting.

## 3. Team Retrospective Highlights

We met for our closing retrospective and used the three guiding questions from the Stage 5 brief.

| Question | What we agreed |
|---|---|
| What worked well as a team? | Each work package had one owner. We met in person every Tuesday. We resolved hard merges together, for example [PR #35](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/35). |
| What challenges did we face, and how were they resolved? | We lost a team member at the start of Sprint 1 and divided her tasks. Our branches sometimes changed the same screens, and we resolved those conflicts together. |
| How can we improve collaboration in the future? | Write a short note after each meeting. Record reviews in GitHub. Agree on a definition of done that includes closing the Jira ticket. Share testing between iPhone and Android. |

**What we are proud of.** As a team of two, we delivered a working v1.0: a live API, an iPhone beta on TestFlight, 2,372 passing tests, and an Arabic-first app with a Simplified Mode for patients who need help.

## 4. Presentation

The [slide deck](TFAQUD-Presentation.html) has 18 slides in one HTML file. Download it and open it in a browser. The [README](../README.md#demo) has a 2-minute demo of our three main features, and the full 8-minute tour is on [YouTube](https://youtu.be/Ldscx9oaQ80).

| Part of the presentation | Slides | Presenter |
|---|---|---|
| Introduction | 1 | Leen and Alanoud |
| The story, problem, solution, and users | 2–6 | Leen |
| Design process | 7–8 | Leen |
| MVP demo | 9 | Alanoud |
| Architecture, roles, and security | 10–12 | Alanoud |
| APIs and integrations | 13 | Leen |
| Deployment and CI/CD | 14 | Alanoud |
| Next steps, project journey, lessons learned, and results | 15–18 | Leen and Alanoud |

## 5. Submission Links

| Deliverable | Link |
|---|---|
| Final report | This document |
| Slide deck | [TFAQUD-Presentation.html](TFAQUD-Presentation.html) |
| Demo video | [2-minute demo in the README](../README.md#demo) · [Full 8-minute tour on YouTube](https://youtu.be/Ldscx9oaQ80) |
| Landing page | [alanoud-aloraydi.github.io/TFAQUD-Landing](https://alanoud-aloraydi.github.io/TFAQUD-Landing/) |
| Source repository | [TFAQUD-Portfolio](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio) |
| Project tracking | [TFQD Jira board](https://holbertonstudents-team-f4bzu0ub.atlassian.net/jira/software/projects/TFQD/boards/3/backlog) |
