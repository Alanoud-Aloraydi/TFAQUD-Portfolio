# Stage 4: MVP Development and Execution

We deployed the TFAQUD v1.0 backend on Render for beta testing, uploaded signed iOS builds to TestFlight, and built a signed Android AAB through CI.

## 1. Team and Sprint Plan

| Member | Responsibilities |
|---|---|
| Alanoud Aloraydi | Team Lead and Project Manager. Coordinates sprints, Jira, and delivery. |
| Leen Algraawi | Source Control Manager. Coordinates branches, pull request reviews, and merges. |

We share development and quality assurance. Jira assignees coordinate follow-up.

**Team change.** Lama Alzahrani was our third member and the Project Manager in Stages 1 to 3. She left the team on October 19, 2026, for an emergency. Alanoud then took over the Project Manager role. This was the second day of Sprint 1, and we divided her planned tasks between us. Holberton's team list still includes her. Her Stage 1 to 3 work remains in the repository history.

### Communication

| Channel | How we used it |
|---|---|
| In-person meeting, every Tuesday, 3+ hours | Sprint planning and review, merging and reviewing pull requests together, and testing on our phones |
| Stand-up, 15 minutes | What each of us finished, what is next, and what blocks us |
| WhatsApp | Daily messages, build links, and quick decisions |
| Discord | Remote meetings and screen sharing when we could not meet |
| Jira | Assignments, sprint boards, and the [sprint review and retrospective record](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-100) |
| GitHub | Pull request descriptions, merges, and CI results (see [Code Reviews](#4-code-reviews)) |

| Sprint | Planned Dates | Planned Focus |
|---|---|---|
| 0 — Shared Foundation | October 15–17, 2026 | Flutter, Flask, PostgreSQL migrations, Docker, and CI |
| 1 — Identity | October 18–24, 2026 | OTP, onboarding, consent, medical profile, and Emergency Card |
| 2 — Care Plan | October 25–31, 2026 | Membership, medication, measurements, and appointments |
| 3 — Daily Care | November 1–7, 2026 | Today, task responses, Simplified Mode, and on-demand readings |
| 4 — Follow-up | November 8–14, 2026 | Reminders, Needs Attention, care history, PDF export, and visit sheets |
| 5 — Release | November 15–21, 2026 | Render beta deployment, CI evidence, and mobile tester distribution |

Dates are planned. [Jira](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-100) has the sprint reviews, retrospectives, and all six sprint views.

### Work Packages, Owners, and Deadlines

The owner is the Jira assignee. The deadline is the last day of the sprint. The delivered date is the first commit of the main feature.

| Sprint | Work package | Owner | Deadline | Delivered | Outcome |
|---|---|---|---|---|---|
| 0 | Flutter and Flask foundations, Docker ([TFQD-5](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-5), [TFQD-6](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-6), [TFQD-8](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-8)) | Alanoud, Leen | Oct 17 | [Oct 18](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/bd7ab50) | 1 day late |
| 0 | API contracts and the Authentica OTP test ([TFQD-11](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-11), [TFQD-12](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-12)) | Leen | Oct 17 | Oct 19 | 2 days late |
| 0 | CI and the Render beta ([TFQD-9](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-9), [TFQD-10](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-10)) | Leen, Alanoud | Oct 17 | [Oct 31](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/be9365a0) and [Nov 4](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/6af3838d) | Moved to Sprints 2 and 3 |
| 1 | S1-A Authentication and account ([TFQD-19](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-19)) | Alanoud | Oct 24 | [Oct 20](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/dc7f584) | On time |
| 1 | S1-B Circle creation and patient consent ([TFQD-20](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-20)) | Alanoud | Oct 24 | [Oct 27](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/9e1253b) | 3 days late |
| 1 | S1-C Medical profile and Emergency Card ([TFQD-21](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-21)) | Leen | Oct 24 | [Oct 27](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/9e1253b) | 3 days late |
| 2 | S2-A Circle management and switcher ([TFQD-60](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-60)) | Alanoud | Oct 31 | [Nov 2](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/4067410f) | 2 days late |
| 2 | S2-B Medication and prayer-time scheduling ([TFQD-61](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-61)) | Leen | Oct 31 | [Oct 27](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/85f73d9) | On time |
| 2 | S2-C Measurements and appointments ([TFQD-62](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-62)) | Alanoud | Oct 31 | [Nov 3](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/2541327) | 3 days late |
| 3 | S3-A Today and Needs Attention ([TFQD-63](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-63)) | Leen | Nov 7 | [Nov 2](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/94c702d) | On time |
| 3 | S3-B Simplified Mode and task responses ([TFQD-64](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-64)) | Leen | Nov 7 | [Nov 7](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/67a12db) | On time |
| 3 | S3-C On-demand measurements ([TFQD-65](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-65)) | Alanoud | Nov 7 | [Nov 7](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/67a12db) | On time |
| 4 | S4-A Care record and PDF export ([TFQD-66](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-66)) | Alanoud | Nov 14 | [Nov 2](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/360142a8) | On time |
| 4 | S4-B Visit sheets and voice notes ([TFQD-67](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-67)) | Leen | Nov 14 | [Nov 3](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/860b1f44) | On time |
| 4 | S4-C Automatic care reminders ([TFQD-68](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-68)) | Alanoud | Nov 14 | [Nov 3](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/7a5dff96) | On time |
| 5 | Render deployment, TestFlight uploads, and device verification ([TFQD-54](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-54) to [TFQD-59](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-59)) | Alanoud, Leen | Nov 21 | Nov 21 | On time |

**How we handled the delays.** Sprint 0 ran one to two days over, so we moved CI and the Render beta to later sprints. Sprints 1 and 2, which began as Lama left, finished two to three days late. We caught up by starting Sprint 3 and 4 work early: Today, the PDF export, visit notes, and reminders were all committed between November 2 and 3. From Sprint 3 on, every work package met its deadline.

## 2. Implemented Scope

| Area | Delivered Behavior |
|---|---|
| OTP | Code requests also use IP and installation ID limits. [TFQD-13](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-13) |
| Medication and prayer times | Dose times are fixed. Today groups items by prayer period. [TFQD-42](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-42) |
| Circle navigation | Users switch between individual circles. Today, Plan, and Record show the selected circle. [TFQD-40](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-40) |
| Appointments | Companions are optional and must be eligible circle managers when selected. [TFQD-44](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-44) |
| Needs Attention | The app derives items from care status. Managers can follow up on out-of-target readings. [TFQD-49](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-49) |
| PDF and visit audio | Flutter generates the PDF with an optional dose execution log. PostgreSQL stores one replaceable visit voice note. [TFQD-53](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-53) · [TFQD-67](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-67) |

## 3. Testing and Deployment

| Check | Evidence |
|---|---|
| Back-end CI | 1,095 tests passed, including PostgreSQL integration tests. [Backend job](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44923578109/job/136904650262) |
| Flutter CI | 1,277 tests passed on source revision `5a9e3cc`. [App job](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44923578109/job/136904649911) |
| Render smoke | `GET /api/v1/health` and `GET /privacy` returned 200. Unauthenticated requests to `/api/v1/home` and `/api/v1/auth/session` returned 401. [API health](https://tfaqud-api.onrender.com/api/v1/health) |
| iOS beta | TestFlight version 1.0.0 builds [466743](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44858331585/job/136707511657) and [466572](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44841278881/job/136652467635) were uploaded. |
| Android build | CI produced a signed AAB. The Play Console version code and release status are unverified. [Build](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44910763319/job/136867085449) |

### Manual Device Testing

We tested TFAQUD on our iPhones across several builds and completed a final round on v1.0.0. Build `466743` is the latest TestFlight upload documented above.

| Area | Scenarios | Manual Result |
|---|---|---|
| Identity and permissions | Phone OTP, invitations, and access across care circles | Passed · [TFQD-54](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-54) |
| Daily care | Medication, measurements, appointments, and Simplified Mode | We found and corrected an onboarding issue before v1.0.0 · [TFQD-55](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-55) |
| Notifications and records | Reminders, Needs Attention, visit audio, and PDF export | Passed · [TFQD-56](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-56) |
| End-to-end care | We tested the same circle using two accounts. Leen acted as the manager in Detailed Mode, and Alanoud acted as the patient in Simplified Mode. We checked care setup, the patient's response, and the manager's review. | Completed on two iPhones · [TFQD-59](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-59) |

**Defect corrected.** We found that an earlier build derived the app mode from the first circle created or joined. Skipping circle setup could force Detailed Mode and prevent the user from joining a circle in Simplified Mode. We updated onboarding in v1.0.0 so users can select their mode and accept a Simplified Mode invitation after skipping setup.

## 4. Code Reviews

Since October 12, every change reached `main` through a pull request, and we merged 78 pull requests. Since November 9, the App and Backend checks run on every push and must pass before a merge. The pull request template asks what changed, which user story it implements, and how it was tested.

The table lists pull requests that the other member reviewed and merged.

| Pull request | Date | Change | Written by | Reviewed and merged by |
|---|---|---|---|---|
| [#10](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/10) | Nov 11 | First full integration of `development`: medication workflows, UTC dose times, sessions that end only at sign-out, and calendar sync | Alanoud and Leen | Leen |
| [#14](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/14) | Nov 11 | Unified item cards, circle member controls, and two migration fixes | Alanoud and Leen | Alanoud |
| [#20](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/20) | Nov 14 | Measurement states, calendar switch per circle, one health summary export, and named missed-dose pushes | Alanoud and Leen | Alanoud |
| [#28](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/28) | Nov 15 | Blood pressure entry, notification taps, a medication fix, and screen-reader labels from both branches | Alanoud and Leen | Leen |
| [#35](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/35) | Nov 16 | Leen's push and Focus-mode work merged by hand with Alanoud's dose controls, keeping her push tests | Leen and Alanoud | Alanoud |
| [#66](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/66) | Nov 21 | Final portfolio documentation | Alanoud | Leen |
| [#69](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/pull/69) | Nov 25 | Snooze fix and the first Android build for Google Play internal testing | Leen and Alanoud | Alanoud |

We reviewed most other pull requests together at our Tuesday meeting before the author merged them. GitHub does not record those reviews. In future projects, we will record each approval in GitHub as well.

## 5. Sprint Reviews

| Sprint | Outcome | Evidence |
|---|---|---|
| 0 | Flutter, Flask, and PostgreSQL foundations. First app and API commits landed Oct 18. | [Foundation](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/bd7ab50) |
| 1 | OTP and onboarding landed. Circle setup, profile, and Emergency Card followed Oct 26–27. | [Identity](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/dc7f584) · [Medical profile](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/9e1253b) |
| 2 | Medication landed Oct 27. Measurements and appointments followed Nov 3. | [Medication](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/85f73d9) · [Measurements](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/2541327) |
| 3 | Today, circle switching, task responses, and Simplified Mode were implemented. | [Today](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/94c702d) · [Simplified Mode](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/67a12db) |
| 4 | Care history, PDF, visit audio, and reminders were refined. | [Care follow-up](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/commit/a63d0a6) |
| 5 | Render beta is live. CI passed 1,095 back-end and 1,277 Flutter tests. TestFlight builds 466743 and 466572 were uploaded. | [CI](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44923578109) · [TestFlight](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44858331585/job/136707511657) |

## 6. Sprint Retrospectives

| Sprint | Improvement Identified |
|---|---|
| 0 | Tracking of planned dates and actual merges |
| 1 | Signed-build coverage for OTP and patient consent |
| 2 | Jira traceability for scheduling and companion rules |
| 3 | Cross-account regression coverage for circle isolation and Needs Attention |
| 4 | Device-level verification of PDF export, audio replacement, and push delivery |
| 5 | Test evidence organized by build and platform |

## 7. Submission Links

| Deliverable | Evidence |
|---|---|
| Sprint planning | [TFQD Jira board](https://holbertonstudents-team-f4bzu0ub.atlassian.net/jira/software/projects/TFQD/boards/3/backlog) |
| Sprint reviews | [Sprint Reviews](#5-sprint-reviews) · [Jira record](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-100) |
| Retrospectives | [Sprint Retrospectives](#6-sprint-retrospectives) · [Jira record](https://holbertonstudents-team-f4bzu0ub.atlassian.net/browse/TFQD-100) |
| Source repository | [TFAQUD-Portfolio](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio) |
| Bug tracking | [TFQD bug filter](https://holbertonstudents-team-f4bzu0ub.atlassian.net/issues/?jql=project%20%3D%20TFQD%20AND%20issuetype%20%3D%20Bug) |
| Testing evidence and results | [CI run](https://github.com/Alanoud-Aloraydi/TFAQUD-Portfolio/actions/runs/44923578109) and [manual device testing](#manual-device-testing) |
| Hosted MVP environment | [Render beta API](https://tfaqud-api.onrender.com/api/v1/health) |
