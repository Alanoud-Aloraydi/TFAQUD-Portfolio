// iOS keeps at most 64 scheduled notifications for an app
const int maxDoseReminders = 60;

const int reminderIdBase = 7000;

const Duration reminderMargin = Duration(seconds: 10);

const Duration appointmentSavedLead = Duration(seconds: 30);

const int reminderDays = 7;

const int cardSnoozeIdBase = reminderIdBase + maxDoseReminders + 1;

// The reminders to come give up as many places so the phone's 64 are never passed
const int maxCardSnoozes = 5;
