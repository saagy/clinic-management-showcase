# A search that got slower with every patient

## The problem

Reception finds patients by name, phone or ID, all day long. With a few dozen patients every search felt instant. To see what growth would do, I filled a test copy of the database with thousands of made-up patients and timed the same searches again.

A phone search over about 6,000 patients took **25 seconds**. The server stops any request after 8 seconds, so at that size the search would simply have failed.

## The cause

One database function decides how well a patient matches what was typed. The first version was a single SQL expression ([`patient_match_rank_before.sql`](../sql/patient_match_rank_before.sql)). It was easy to read, but PostgreSQL placed the phone and name clean-up inside every rule that used it. Each patient's details were worked out many times over, even when the first rule had already settled the answer.

## The fix

[`patient_match_rank.sql`](../sql/patient_match_rank.sql) has the same rules, written as steps:

1. Look at the typed text first: is it an ID, a phone or a name?
2. Work out only what that kind of search needs, once.
3. Stop as soon as the answer is known.

An index was not the answer here. The rules compare the start, middle and end of phone numbers and accept several spellings of a name, so the function has to look at each patient. The goal was to make each look cheap.

## The result

On the test server with about 6,000 patients, the phone search went from **25 s to 0.33 s**.

The benchmark in this repository repeats the comparison on 10,000 made-up patients, using PostgreSQL in memory. On my laptop:

| Search | Before | After | Faster |
| --- | ---: | ---: | ---: |
| Name | 7.8 s | 0.33 s | 24x |
| Phone | 15.6 s | 0.76 s | 20x |
| End of a phone | 6.7 s | 0.46 s | 15x |
| ID | 3.1 s | 0.26 s | 12x |

Run it yourself with `npm ci && npm run bench`. Times vary by computer. The benchmark also stops with an error if the two versions ever return different patients.

## Keeping it fixed

- **Same answers.** Old and new were compared on thousands of patient and search pairs before release, with no differences.
- **Two languages, one set of cases.** Some lists are filtered on the device, so the rules also exist in Dart. Both versions run [the same cases](../cases/patient_search.json), so they can't drift apart unnoticed.
- **A speed test.** The app's database tests now include large made-up data and fail if a search becomes slow again.
