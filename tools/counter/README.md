# The return counter

It answers one question: of the people who start Kizuna on a day, how many come back the next day?

## Switch it on

1. Open your Supabase project, then **SQL Editor**, and choose **New query**.
2. Paste everything in `counter.sql` and press **Run**. Do this once.
3. Put the project's address and its publishable key (both meant to be public) in `address.txt`, one on each line, then run `python3 tools/page.py`.

With no `address.txt` the game sends nothing at all.

## Read it

In Supabase, open **Table Editor** and choose **kizuna_returns**. Each row is one starting day:

- **new_players**: started their first journey that day
- **back_next_day**: opened the game again the day after
- **back_within_7_days**: opened it again within a week
- **percent_next_day**: back_next_day as a share of new_players

Wait until the next day is over before reading a day's percent.

A free Supabase project pauses after about a week with almost no activity. If the numbers stop, open the project and choose to restore it.

## What it doesn't know

- A person who plays on two devices counts as two new players, and so does one who clears their browser.
- On iPhone, the home screen copy may count as a second new player on older versions (before iOS 17.2).
- Anyone who switches counting off, blocks it, or has their browser ask sites not to track them isn't counted.
- The publishable key is public, so a determined person could add false counts. They can't read or change anything.
