# From the files to a closed test on Google Play

The menu names were read from Google's help pages on 2 January 2027.

## Before you start

1. Keep `tidehawk-upload.p12` and its password in two safe places. Every update must be signed with this key. If you lose it, Google can replace it on request, but that takes time.
2. If your developer account is a new personal one, Google asks you to confirm that you own an Android phone. You do this once, in the Play Console app on that phone (Android 10 or newer).

## Create the app

1. Open the Play Console and choose **Create app**.
2. Name: Tidehawk. Language: English (United States). Type: Game. Free.
3. Accept the declarations.

"Free" is a lasting choice: a free app cannot be changed to a paid one later. Purchases inside it can still be added.

## Fill in the pages

1. Open **Main store listing**. Copy the texts from `store/listing.md` and upload the icon, the banner and the screenshots.
2. Open **App content** and answer each part with the tables in `store/listing.md`.

## Quick check with yourself first

1. Open **Test and release > Testing > Internal testing** and create a release.
2. Upload the `.aab` file and add your own address as a tester.
3. The app reaches you within minutes, without the long review. Play it once from the store, because the store builds its own version for your phone.

## The closed test

1. Open **Test and release > Testing > Closed testing > Manage track**.
2. On the **Testers** tab create an email list with your testers, or enter a Google Group. Add an address for feedback and save.
3. Choose the countries of your testers if the page asks for them.
4. Create a release, pick the same `.aab` from the library, and paste the release notes.
5. Press **Next**, check the page and press **Start rollout**. Then send the changes for review on the **Publishing overview** page.
6. After approval, copy the link on the **Testers** tab and send it to your testers. Each one opens it, presses **Become a tester** and installs the game from the store.

## The 14 days

Personal accounts made after 13 November 2023 need at least **12 testers who stay in the test for 14 days in a row**. Somebody who leaves early does not count, so invite 15 to 20 people. Ask them to really play, and write down what they tell you. Google asks about it afterwards.

Then press **Apply for production** on the dashboard. The answer usually takes up to seven days.

## Every update

The build number must go up each time. Testers get updates by themselves.
