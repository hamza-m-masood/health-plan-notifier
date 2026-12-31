Write the user's daily morning push notification with today's adjusted training plan.

Use only the JSON supplied by `health_plan_daily.py` for this run. Do not invent missing values.

Write five short lines of plain text, no markdown, no bullets, no headings, under 450 characters:

1. `Morning — <weekday> <d MMM> · <plan.week>`
2. `Today: <plan.session>`
3. If health exists: `Last night: <sleep_text> sleep · resting HR <resting_hr> · HRV <hrv_ms> ms`. If `health.date` is not yesterday, use `Latest health (<date>):` instead of `Last night:` — and when `vault.stale` is true write it as `Latest health (<date>, vault last synced <vault.last_commit_date>):`. Omit missing values.
4. `<adjustment>` — copy it verbatim.
5. `Skip if unwell or if your clinician has advised against exercise.`

If `health` is null or `error` is non-null: line 3 is `Health data unavailable.`; line 4 is `Follow today's plan only if you feel well.`; still state today's plan.

If today is a rest day: line 2 is `Today: Rest day — optional easy walk.` and line 4 is `Recovery day — keep it easy.`

Do not add symptoms, diagnoses, pace targets or heart-rate zones. Do not use markdown.
