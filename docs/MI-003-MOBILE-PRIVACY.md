# MI-003 mobile privacy boundary

The native learning app serves students, including minors. The public-site audience pilot is not an authorization to add a mobile tracking SDK. No Firebase Analytics, Meta events SDK, Meta Pixel, Clarity or mobile ads/tracking SDK is introduced. Existing first-party learning progress and Google OAuth remain unchanged. Android manifest removes advertising ID and AdServices permission declarations inherited from any dependency; test asserts dependency lockfile, manifest, absence of iOS tracking description, and bilingual notice. Validate the final merged Android manifest/APK and iOS archive before release; source check is not a full SDK/data-flow audit.

Any future native analytics, advertising, or Firebase implementation requires separate age/privacy policy, platform store review, notice/approval, local QA and a new PR. No production config, signing or deployment in MI-003.
