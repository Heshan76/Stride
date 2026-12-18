# Stride

Flutter prototype for Android, iOS and web. From this directory run

    flutter pub get
    flutter run -d chrome

Run flutter test for the dashboard, workout timer, BMI and meal workflow.

## Photo estimates (optional, local web development)

In a separate terminal with OPENAI_API_KEY set in its environment, run

    dart run tool/meals.dart

In the app terminal run

    flutter run -d chrome --web-port=7357 --dart-define=MEAL_URL=http://127.0.0.1:8787/meal

Select Meals, add a meal, choose a photo and explicitly send it for estimation. The service forwards the image to OpenAI and may incur API charges. Review the estimate before saving. JPEG, PNG and WebP up to 5 MB are accepted. Keep the key on the server. This local demo service lacks authentication and should stay on loopback. Mobile deployment needs an authenticated HTTPS backend.

## Prototype limitations

Tap the trainer to toggle focus mode. Twenty exercises use looping rendered poses from eight bundled sprite sheets. Home and Outdoor share routines. Some require dumbbells. Gym adds four exclusive exercises. The motions are illustrative and have not been reviewed for exercise technique. Location changes accessory moves, level changes rounds and interval lengths. A skipped work interval makes the session practice-only. Stay on the workout screen while timing.

BMI and nutrition numbers are estimates. Protein uses a selectable rate multiplied by current weight in kg. No personalized medical guidance. Local preferences store history and meal entries without encryption. Photos are not saved by the app. Clearing app or browser storage removes your data.


## Workout voice controls

After installing dependencies with flutter pub get, fully restart the app. Tap the microphone during an active workout and choose Enable mic. Grant speech and microphone permissions if prompted. Green means listening, amber means starting or reconnecting. Recognition is in English and may use your platform provider's online service. The microphone turns off when you leave the workout or background the app. Some devices pause recognition between commands. Tap the mic to turn it off or to retry after an error.

- Pause / Resume
- Next exercise / Previous exercise
- Restart (current interval)
- Skip rest (during rest only)
- Stop listening

The speaker button independently toggles spoken exercise and rest announcements for the current workout. For browser testing, use Chrome on localhost or HTTPS. Voice availability depends on device and browser support. Manual controls remain available.


## BMI and daily targets

Use BMI to type your measurements. Change units independently. The initial 175 cm and 70 kg are examples. Enter your age, choose the sex equation and usual activity, then select a weight goal, meal count and protein basis. Tap Save result to update Meals. Changing tabs discards unsaved edits. Saving without a complete profile clears daily targets. Old meals without fiber are marked incomplete.

BMI uses kg divided by height in metres squared. Categories follow the CDC adult cutoffs at 18.5, 25 and 30. The displayed weight interval is rounded inward to tenths. Distance to that interval is descriptive, not a prescription.

Maintenance uses Health Canada adult DRI equations for age, sex, height, weight and activity. Stride applies a fixed illustrative adjustment of minus or plus 300 kcal for loss or gain. Even meal splits are optional planning estimates. Protein presets are 0.8 g/kg for general use and 1.2 or 1.6 for athletic training. Fiber uses 14 g per 1,000 kcal. These are starting estimates for generally healthy adults 20 and older.

App limits are conservative design choices, not medical thresholds. No automated plan for BMI below 16 or above 45, loss below BMI 20, gain at BMI 25 or higher, or targets outside 1,500–5,500 kcal/day. Individual needs may differ even within these bounds.

- [Adult BMI](https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html)
- [Energy equations](https://www.canada.ca/en/health-canada/services/food-nutrition/healthy-eating/dietary-reference-intakes/tables/equations-estimate-energy-requirement.html)
- [Protein and fiber](https://www.canada.ca/en/health-canada/services/food-nutrition/healthy-eating/dietary-reference-intakes/tables/reference-values-macronutrients.html)
- [Sports nutrition](https://ods.od.nih.gov/factsheets/ExerciseAndAthleticPerformance-HealthProfessional/)

