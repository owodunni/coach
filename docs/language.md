# Language

We use one language, a ubiquitous language model, throughout the code, the docs and
the app. Following Domain-Driven Design, and using the correct language as the basis
that we model our software on, allows us to build software that matches the real world
that it models.

**The app's wiki is the glossary.** Read it in the app, under Exercises, or in the code:

- [Glossary.elm](../src/Wiki/Glossary.elm) says what every word means.
- [Library.elm](../src/Wiki/Library.elm) says what it is made of. That is checked
  against the types, so it does not compile when the two disagree.

This page has only what an athlete does not need to know.

## Changing a word

Change its text in `Glossary.elm` first, and then the types and the rest of the code
with it. A new word also needs an article in `Library.elm`. Do it all in one change.

The wiki links a word wherever it is mentioned, so use each word in one meaning within a context:
"a fixed time", not "a set time". A word can mean something else in another context, when that is the natural word there
and nobody can mix them up. A block has a **goal**, such as 5–7 rounds, and the athlete has one too, such as getting
stronger: [planned](features.md#your-own-goal), and always "your goal". A text about the one never links to the other.

**Push** and **pull** are zones, but a text can also say
"push with your legs". So a text never links them (`Wiki/LinkedText.elm`), and only a drawing, the names below it and a list do. Their articles link to each other by hand, in `Wiki/Page.elm`.

## Words to avoid

| Instead of                        | Say                | Because                              |
| --------------------------------- | ------------------ | ------------------------------------ |
| Part, section, piece              | Block              | One word is enough                   |
| Block, for a piece of a clock     | Phase, segment     | A block belongs to a workout         |
| Movement                          | Exercise, set      | A set is an exercise with a target   |
| Dose                              | Target, load       | They are two things                  |
| Scheme                            | Format             | A rep scheme is something else       |
| Set, for all the exercises        | Round              | A set is one exercise                |
| Circuit                           | Round              | A round is one pass through the sets |
| Reference, credit                 | Source             | One word is enough                   |
| Modified                          | Scaled             | The change itself says why           |
| Performance log                   | Result             | Plainer                              |
| Movement function, pattern        | Function           | An exercise has it                   |
| Muscle group                      | Muscle             | One word is enough                   |
| Body part                         | Zone               | One word is enough                   |
| Zone, for a heart rate            | Intensity          | A zone is a part of the body         |
| Format, for a couplet             | Couplet, triplet   | A format is how a block is timed     |
| Pairing, for exercises            | Couplet, zones     | A pairing is of two blocks           |
| Time domain                       | Duration           | One word is enough                   |
| Cardio                            | Monostructural     | It names the modality                |
| Programme, for one workout        | Prescription       | Programming is over many days        |
| Skill level                       | Level              | A skill is a small exercise          |
| Scaling, for another exercise     | Substitute         | A scaling is still the same exercise |
| Alternative, for an exercise      | Option, substitute | Only an option is Rx                 |
| Link, match, between blocks       | Pairing            | A link leads to another page         |
| Copy, version, of a workout       | Remix              | It says what it was made from        |
| Generated, random                 | Composed           | It follows the pairings              |
| WOD                               | Workout of the day | Only the wiki gives the short form   |
| Box, for the equipment            | Plyo box           | A box is a gym                       |
| Skill, for the whole exercise     | Exercise           | A skill prepares for a bigger one    |
| Drill, progression                | Skill, skill block | They are what you practise first     |
| Beginner, intermediate            | Level              | You judge it yourself                |
| For quality, not for time         | At your own pace   | It says what you do                  |
| Rounds with rest                  | At your own pace   | It can be without rest               |
| Stretching, mobility, for a block | Cool-down          | A stretch is an exercise             |
| Aim, target, for a block          | Goal               | A set has a target                   |
| Max, max effort                   | As many as you can | It is a target                       |
| Beat swing                        | Kip swing          | One name is enough                   |
| Type, for CrossFit or HIIT        | Style              | Too close to kind                    |
| Gymnastics, for a style           | Calisthenics       | Gymnastics is a modality             |
| Flow, for an exercise             | Exercise           | A flow chains a few exercises        |
| Video workout                     | Follow-along       | An exercise can have a video too     |

## Left out

- **General** and **specific** warm-ups are not kinds of their own. The pairings of a warm-up say what it
  prepares for, and one without pairings fits any workout.
- **Accessory** work is not a kind of block. Real boards have it, so importing may bring it back.
- **Session** and **track**, for a gym with several classes or versions of a day.
- **Free flow**, where you make up the next exercise as you go. You need no app for that.
- **Tie-break**, for competitions.
- **Practice plan**, such as three days a week for three weeks. Its days are skill blocks,
  but a workout cannot be practice alone: it ends with a main block.
- **Accumulate**, for a time filled in as many goes as you need. Say it in a note on the set.
- **Periodisation** and **deload weeks**, for programmes of many weeks. We go for
  variance instead.

## Not in the types yet

The words from "Programming Basics: Part 1", by Eric O’Connor for CrossFit,
such as function, modality, volume and stimulus, are only in the wiki. When the app starts
to use one, give it a type and say in `Library.elm` what it is made of.
