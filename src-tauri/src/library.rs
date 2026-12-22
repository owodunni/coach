use std::num::NonZeroU32;

use serde::{Deserialize, Serialize};

/// The workouts and exercises the app knows.
#[derive(Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct Library {
    exercises: Vec<Exercise>,
    workouts: Vec<Workout>,
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct Exercise {
    id: String,
    name: String,
    /// Other names an imported workout may use.
    aliases: Vec<String>,
    equipment: Vec<Equipment>,
    summary: String,
    steps: Vec<String>,
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
enum Equipment {
    Barbell,
    Box,
    Dumbbells,
    JumpRope,
    Kettlebell,
    PullUpBar,
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct Workout {
    id: String,
    name: String,
    company: Company,
    format: Format,
    movements: Vec<Movement>,
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
enum Company {
    Solo,
    Partner,
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(
    tag = "type",
    rename_all = "camelCase",
    rename_all_fields = "camelCase",
    deny_unknown_fields
)]
enum Format {
    ForTime {
        rounds: NonZeroU32,
        cap_seconds: NonZeroU32,
    },
    Amrap {
        seconds: NonZeroU32,
    },
    Emom {
        rounds: NonZeroU32,
    },
    Intervals {
        rounds: NonZeroU32,
        work_seconds: NonZeroU32,
        rest_seconds: NonZeroU32,
    },
}

#[derive(Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct Movement {
    exercise: String,
    dose: String,
}

#[tauri::command]
pub fn library() -> Result<Library, String> {
    serde_json::from_str(include_str!("../library.json")).map_err(|error| error.to_string())
}

#[cfg(test)]
mod tests {
    use std::collections::HashSet;

    use super::library;

    #[test]
    fn every_movement_is_a_known_exercise() {
        let library = library().expect("library.json is valid");
        let known: HashSet<&str> = library.exercises.iter().map(|e| e.id.as_str()).collect();
        for workout in &library.workouts {
            assert!(!workout.movements.is_empty(), "{} is empty", workout.id);
            for movement in &workout.movements {
                assert!(
                    known.contains(movement.exercise.as_str()),
                    "{} uses unknown exercise {}",
                    workout.id,
                    movement.exercise
                );
            }
        }
    }

    #[test]
    fn ids_are_unique() {
        let library = library().expect("library.json is valid");
        let exercises: HashSet<&str> = library.exercises.iter().map(|e| e.id.as_str()).collect();
        let workouts: HashSet<&str> = library.workouts.iter().map(|w| w.id.as_str()).collect();
        assert_eq!(exercises.len(), library.exercises.len());
        assert_eq!(workouts.len(), library.workouts.len());
    }
}
