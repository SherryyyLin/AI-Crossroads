# AI Crossroads

**A dialogue-based game that helps college students think critically about AI in higher education.**
Draw a real-world scenario card, discuss it, then vote, challenge, or debate.
This is the iPhone and iPad version of my tabletop board game, published in the
AIED 2026 proceedings ([paper](https://doi.org/10.1007/978-3-032-29788-4_70)).

![Platform](https://img.shields.io/badge/platform-iOS%2017%2B%20%7C%20iPadOS%2017%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5-orange)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-informational)
![Players](https://img.shields.io/badge/players-4--10-green)
![License](https://img.shields.io/badge/license-CC%20BY--NC--ND%204.0-lightgrey)[

▶️ [Watch the demo on YouTube](https://youtu.be/-wDvxjSKetk)
🤝 **Instructors wanted:** I am looking for faculty in engineering, computer
science, and other fields to co-develop new scenario cards.
[See how to collaborate](#collaborate-with-me).

---

## Why I made this

College students, faculty, and administrators all use AI now, but the rules
for using it are often handed down instead of discussed. AI Crossroads turns
those gray areas into scenarios that players have to talk through: using AI
to brainstorm an essay, to check code, or to track whether students are
paying attention in class.

The game does not give a "right answer". It asks players to take a position,
explain their reasoning, and listen to people who see it differently.

**One scenario, many perspectives.** The same situation can look very
different depending on who you are and what you value. In an earlier study of
the board game, one player said a classroom attention tracker *"could create
psychological pressure for students."* Another player looked at it from a
parent's point of view and saw a way to know whether a student is following
the lecture.

### Grounded in real use cases

The 36 scenario cards are based on the **U.S. Department of Education AI use
cases** and the **U.S. Department of Labor AI Literacy Framework (2026)**. They
cover three groups in higher education:

| Students | Faculty | Administrators |
| --- | --- | --- |
| Proper use for coursework and learning support | Teaching, oversight, and feedback | Monitoring and decision-making |

## How to play

1. **Roll** two dice and move forward by the total.
2. **Draw** a scenario card and read it aloud. There are two kinds of cards:
   - **Consensus card (18)**: the group discusses the scenario and works
     toward a shared judgment.
   - **Make-a-Case card (18)**: the active player takes a position and gives
     reasons before the group decides.
3. **Judge** the outcome: the group gives a thumbs up (positive) or thumbs
   down (negative).
4. **Move** by rolling the matching color die: forward if the outcome is
   positive, backward if it is negative.
5. The first player to reach **FINISH** wins.

**Special rules**

- **Challenge**: any player may challenge the active player's judgment by
  proposing the opposite judgment and explaining why. The group votes. If the
  challenge is accepted, the challenger's outcome decides the movement.
- **Debate**: if two players land on the same space, they draw a Make-a-Case
  card and argue opposite sides. The rest of the group votes for the more
  convincing argument. The winner moves 3 spaces forward.

Stuck during a discussion? Tap **💡 Hint** to see guiding questions for that
card and how different groups, such as students or administrators, might see it.

## Features

- **36 scenario cards** (18 Consensus, 18 Make-a-Case), each with discussion hints
- **Two boards**: a short board and a long board for longer sessions
- **Vote, Challenge, and Debate** built into the game flow
- **Play on one device**, or **host a room** that other devices join over
  Wi‑Fi (on iPad, the room can be a shared class display)
- **3D red and green dice** and a winner screen with sound and haptics
- **Zoomable flow chart** that explains how a round works
- **PDF card review** that you can save or share after the game
- **Accessible**: VoiceOver labels, Dynamic Type, and − / + text size buttons

## Screenshots

| Home | Group Vote | How to Play | Winner |
| --- | --- | --- | --- |
| <img src="docs/screenshots/home.jpg" width="200"> | <img src="docs/screenshots/group-vote.jpg" width="200"> | <img src="docs/screenshots/how-to-play.jpg" width="200"> | <img src="docs/screenshots/winner.jpg" width="200"> |

## Collaborate with me

The current 36 cards cover AI use across higher education in general. Every
major meets AI in its own way, and I want the game to reach more students by
adding scenarios for specific fields.

I especially welcome instructors in **engineering** and **computer science**.
For example, scenarios could cover:

- Using AI coding assistants in programming assignments
- AI-generated designs, simulations, or calculations in engineering projects
- Who is responsible when an AI system in a student project makes a mistake

If you teach in any field and would like to try the game in your class or
build scenario cards for your students, please email me at
sherrylin417@outlook.com or reach out on
[LinkedIn](https://www.linkedin.com/in/qiao-lin-99a460329).
We can design the new scenarios together.

## Getting Started

### Requirements
- Xcode 16 or later
- iOS / iPadOS 17.0 or later (simulator or device)

### Run the app
1. Clone this repository and open `AICrossroads.xcodeproj`.
2. Choose the **AICrossroads** scheme and an iPhone or iPad simulator.
3. Press **⌘R**.

To run on your own device, select your team under
**Signing & Capabilities**.

### Multiplayer

All devices must be on the same Wi‑Fi network. The first time you open a
room, iOS asks for **Local Network** permission. Tap **Allow**. Devices find
each other with Bonjour and connect over the local network.

### Run the tests

The game rules live in the `GameCore` Swift package and are tested with
Swift Testing:

```bash
cd Packages/GameCore
swift test
```

## Project Structure

```
AICrossroads/
├── App/                 # SwiftUI screens, networking, cards, boards, sound
├── Packages/GameCore/   # Game rules and unit tests
├── Configuration/       # Build settings
└── docs/screenshots/    # Images for this README
```

## Built With

| Area | Technology |
| --- | --- |
| UI | SwiftUI, UIKit (`UIScrollView` for the zoomable chart) |
| Game logic | Swift Package (GameCore), Swift Testing |
| Multiplayer | Apple Network framework (Bonjour) |
| Card data | Codable + JSON |
| 3D dice | RealityKit |
| Sound and haptics | AVFoundation, SwiftUI sensory feedback |
| Export | `ImageRenderer` to PDF |

## Research
AI Crossroads was first designed and studied as a physical board game:

> Lin, Q., & Wang, R. (2026). A dialogue-based board game for AI literacy in
> higher education. In *Artificial Intelligence in Education (AIED 2026)*,
> Communications in Computer and Information Science. Springer.
> https://doi.org/10.1007/978-3-032-29788-4_70

## License

The whole project, code and game content, is licensed under
[CC BY-NC-ND 4.0](LICENSE).

- You may use the app to play AI Crossroads with your class, and share the
  project unchanged with credit.
- No commercial use.
- To adapt the game or the code, please [contact me](#collaborate-with-me)
  first so we can work on it together.

## Author

**Qiao Lin**, game designer and developer<br>
[LinkedIn](https://www.linkedin.com/in/qiao-lin-99a460329) · sherrylin417@outlook.com

*AI is a tool. Our choices shape tomorrow.*
