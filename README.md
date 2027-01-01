

<!-- PROJECT LOGO -->
<br />
<p align="center">
  <a href="https://github.com/jaysavsani07/math-metrix">
    <img src="store/play_store_icon_512.png" width="128" alt="Math Matrix app icon">
  </a>

  <h3 align="center">Math Matrix : Train Your Brain, Improve Math Skill</h3>

  <p align="center">
    <a href="https://play.google.com/store/apps/details?id=com.nividata.mathmatrix"><img src="store/badge_google_play.png" height="50" alt="Google Play" title="Math Matrix"/></a>
  </p>
</p>

  <h3 align="center">Try our new Math Riddle Game</h3>
  <p align="center">
    <a href="https://github.com/nividata-consultancy/math-riddle-free"><img src="screenshots/Math-Riddle_Banner.png" height="120" alt="Github" title="Math Riddle"/></a>
  </p>
<h3 align="center">11 quick math games that train your brain, for all ages.</h3>
<br />

<p align="center">
  <img src="store/feature_graphic_1024x500.png" alt="Math Matrix: quick math games">
</p>

## Screenshots

<table>
  <tr>
    <td align="center" width="25%"><img src="screenshots/main_page.webp" width="180" alt="Main page"><br>Main page</td>
    <td align="center" width="25%"><img src="screenshots/calculator.webp" width="180" alt="Calculator"><br>Calculator</td>
    <td align="center" width="25%"><img src="screenshots/picture_puzzle.webp" width="180" alt="Picture puzzle"><br>Picture puzzle</td>
    <td align="center" width="25%"><img src="screenshots/math_grid.webp" width="180" alt="Math grid"><br>Math grid</td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="screenshots/number_pyramid.webp" width="180" alt="Number pyramid"><br>Number pyramid</td>
    <td align="center" width="25%"><img src="screenshots/magic_triangle.webp" width="180" alt="Magic triangle"><br>Magic triangle</td>
    <td align="center" width="25%"><img src="screenshots/mathematical_pairs.webp" width="180" alt="Mathematical pairs"><br>Mathematical pairs</td>
    <td align="center" width="25%"><img src="screenshots/new_best_score.webp" width="180" alt="New best score"><br>New best score</td>
  </tr>
</table>

## What's new in 2.0.0

- A new look for the whole app, with big, colourful blocks
- New sounds and background music
- Math Grid gives a point for every number you make
- Number Pyramid gives a point for every row you finish
- Mental Arithmetic shows the answer step by step
- Clearer rules, hints and score screens
- A new app icon and start screen

## The games

The games are in 3 groups. Every game has a clock, and your best score is saved on your phone.

### Math Puzzle

Quick sums with plus, minus, times and divide.

| Game | How to play |
|---|---|
| **Calculator** | Solve the sum before the block lands. |
| **Guess the sign** | Tap the missing sign before the block lands. |
| **Correct answer** | Tap the missing number before the block lands. |
| **Quick calculation** | One long clock. Solve as many sums as you can. Each right answer gives you a little more time. |

### Memory Puzzle

Keep numbers and signs in your head while you solve.

| Game | How to play |
|---|---|
| **Mental arithmetic** | Numbers and signs come one at a time. Solve them in your head, from left to right: 2 + 4 ÷ 2 = 3. |
| **Square root** | Find the number that, times itself, makes the number shown. For √9 it is 3. |
| **Mathematical pairs** | Match each sum with its answer until all the cards are gone. |
| **Math grid** | Tap numbers in the 9 × 9 grid that add up to the number on the block. |

### Train Your Brain

Puzzles that need a little more thinking.

| Game | How to play |
|---|---|
| **Magic triangle** | Place the numbers so that every side adds up to the number in the middle. |
| **Picture puzzle** | Each picture hides a number. Find the answer of the last row. |
| **Number pyramid** | Each brick is the sum of the two bricks under it. Fill the whole pyramid. |

## Run the app

You need [Flutter](https://docs.flutter.dev/get-started/install).

```
flutter pub get
flutter run
```

Android builds read the signing key from `android/key.properties`, which is not in this repository. Create that file with your own `storePassword`, `keyPassword`, `keyAlias` and `storeFile` before you build for Android.

## ⚠️ Warning: This Repository is for Learning Purposes Only ⚠️
Dear users,

We would like to emphasize that this repository is intended for educational and learning purposes only. It is not meant to be directly used to create or update applications for commercial use, including publishing on app stores like the Android Play Store and/or App Store.

Please note the following:

1. **Educational Use Only**: The code and resources provided here are designed to help learners understand concepts and improve their skills.

2. **Avoid Plagiarism**: Copying and submitting code from this repository as your own for academic or professional purposes is considered plagiarism. Make sure to use the knowledge gained here to build your own unique projects.

3. **Commercial Usage Prohibited**: You are strictly prohibited from using this code to create apps for commercial purposes, including but not limited to monetization through app stores, advertisements, or any other revenue-generating means.

4. **Contribution Guidelines**: If you wish to contribute to this project, please review the guidelines provided in the repository. Contributions should align with the educational and learning focus of this project.

If you have any questions or concerns about the usage of this repository, please feel free to reach out to us via [Nividata Consultancy](https://www.nividata.com/contact/).

Thank you for your understanding and cooperation in maintaining the educational integrity of this project.


## Crashlytics and Analytics
To enable Firebase Crashlytics and Analytics, do the following:

1. Create a new project in
   [console.firebase.google.com](https://console.firebase.google.com/).
   Call the Firebase project whatever you like; just **remember the name**.
   You don't need to enable Analytics in the project if you don't want to.
2. [Install `firebase-tools`](https://firebase.google.com/docs/cli?authuser=0#setup_update_cli)
   on your machine.
3. [Install `flutterfire` CLI](https://firebase.flutter.dev/docs/cli#installation)
   on your machine.
4. In the root of this project (the directory containing `pubspec.yaml`),
   run the following:
    - `flutterfire configure`
        - This command asks you for the name of the Firebase project
          that you created earlier, and the list of target platforms you support.
          As of April 2022, only `android` and `ios` are fully
          supported by Crashlytics.
        - The command rewrites `lib/firebase_options.dart` with
          the correct code.
5. Go to `lib/main.dart` and uncomment the lines that relate to Crashlytics and Analytics.

You should now be able to see crashes, errors, and
severe log messages in
[console.firebase.google.com](https://console.firebase.google.com/).
To test, add a button to your project, and throw whatever
exception you like when the player presses it.

```dart
TextButton(
  onPressed: () => throw StateError('whoa!'),
  child: Text('Test Crashlytics'),
)
```

## Built With
Math Matrix is built with [Flutter](https://flutter.dev/), a free, open source toolkit from Google for making apps for many kinds of devices from one codebase. Flutter apps are written in Dart.
* [Getting started with Flutter](https://flutter.dev/docs).
* [Dart](https://dart.dev/)

<!-- ROADMAP -->
## Roadmap

See the [open issues](https://github.com/jaysavsani07/math-metrix/issues) for a list of proposed features (and known issues).


<!-- CONTRIBUTING -->
## Contributing

Contributions are what make the open source community such an amazing place to be learn, inspire, and create. Any contributions you make are **greatly appreciated**.

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

<!-- CONTACT -->
## Contact

[Nividata Consultancy](https://www.nividata.com/contact/)

## Developer

[Mehul Makwana](https://www.linkedin.com/in/mehul-makwana-430326b9/)

<!-- ACKNOWLEDGEMENTS -->
## Open source libraries used in this app

* [provider](https://pub.dev/packages/provider)
* [vsync_provider](https://pub.dev/packages/vsync_provider)
* [get_it](https://pub.dev/packages/get_it)
* [shared_preferences](https://pub.dev/packages/shared_preferences)
* [flutter_svg](https://pub.dev/packages/flutter_svg)
* [tuple](https://pub.dev/packages/tuple)
* [package_info_plus](https://pub.dev/packages/package_info_plus)
* [store_redirect](https://pub.dev/packages/store_redirect)
* [flutter_soloud](https://pub.dev/packages/flutter_soloud)

The font is [Rubik](https://fonts.google.com/specimen/Rubik), free under the Open Font License.
