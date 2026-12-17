import Foundation

/// 아이폰 앱과 워치 앱이 함께 쓰는 동기화 모델 (두 타깃에 모두 포함).
struct WatchHint: Codable, Equatable {
    var weight: Double?
    var target: Int
    var weightAt: Date?
}

struct WatchPayload: Codable, Equatable {
    var english = false
    var exercises: [Exercise] = []
    var restSeconds = 60
    var defaultSets = 3
    var dayKey = ""
    var today: [String: [LoggedSet]] = [:]
    var hints: [String: WatchHint] = [:]
    /// 운동별 세트 수 변경(마지막으로 바꾼 쪽이 우선), 기본 세트 수를 바꾼 시각, 아이폰이 처리를 끝낸 워치 세트 ID.
    var sortMode: String?
    var overrides: [String: WatchPlanned]?
    var defaultSetsAt: Date?
    var acked: [UUID]?

    static var standalone: WatchPayload {
        WatchPayload(english: !(Locale.preferredLanguages.first?.hasPrefix("ko") ?? false), exercises: Array(Exercise.builtIn.filter { $0.tracking != .cardio }.prefix(7)))
    }
}

extension Exercise {
    /// 기본 운동의 영어 이름(아이폰·워치 공용).
    static let englishNames: [String: String] = [
        "treadmill": "Treadmill", "shoulderpress": "Shoulder Press", "latpulldown": "Lat Pulldown", "reardelt": "Rear Delt Machine",
        "legextension": "Seated Leg Extension", "legcurl": "Leg Curl", "legpress": "Leg Press", "armcurl": "Arm Curl Machine",
        "pushup": "Push-ups", "squat": "Squats", "lunge": "Lunges", "plank": "Plank", "bodyinversion": "Body Inversion", "burpee": "Burpees",
        "mountain": "Mountain Climbers", "dip": "Triceps Dips", "legraise": "Leg Raises", "crunch": "Crunches",
        "bridge": "Glute Bridge", "jumpjack": "Jumping Jacks", "inchworm": "Inchworms", "benchpress": "Bench Press",
        "dumbbellrow": "Dumbbell Row", "deadlift": "Deadlift", "lateralraise": "Lateral Raises", "calfraise": "Calf Raises", "barbellrow": "Barbell Row", "overheadpress": "Overhead Press", "inclinepress": "Incline Bench Press", "dbpress": "Dumbbell Press", "dbcurl": "Dumbbell Curl", "barbellcurl": "Barbell Curl", "hammercurl": "Hammer Curl", "tricepsext": "Triceps Extension", "frontsquat": "Front Squat", "rdl": "Romanian Deadlift", "hipthrust": "Hip Thrust", "goblet": "Goblet Squat", "shrug": "Shrugs", "facepull": "Face Pull", "seatedrow": "Seated Cable Row", "chestpress": "Chest Press Machine", "pecdeck": "Pec Deck Fly", "pushdown": "Cable Pushdown", "pullup": "Pull-ups", "chinup": "Chin-ups", "situp": "Sit-ups", "russian": "Russian Twist", "sideplank": "Side Plank"
    ]
}

/// 입력한 무게와 입력 시각(나중에 입력한 쪽이 우선).
struct WatchWeight: Codable, Equatable {
    var weight: Double
    var at: Date
}

struct WatchPlanned: Codable, Equatable {
    var count: Int
    var at: Date
}

struct WatchDeleteMessage: Codable, Equatable {
    var exerciseID: String
    var dayKey: String
    var setID: UUID
}

struct WatchPlannedMessage: Codable, Equatable {
    var exerciseID: String
    var dayKey: String
    var planned: WatchPlanned
}

/// 워치가 아이폰으로 보내는 전체 상태(여러 번 보내도 안전). 세트 추가·삭제·세트 수 변경을 한꺼번에 담는다.
struct WatchState: Codable, Equatable {
    var sets: [WatchSetMessage] = []
    var deletes: [WatchDeleteMessage] = []
    var planned: [WatchPlannedMessage] = []
    var weights: [String: WatchWeight]?
}

struct WatchSetMessage: Codable, Equatable {
    var exerciseID: String
    var dayKey: String
    var set: LoggedSet
}

enum WatchKey {
    static let payload = "payload"
    static let set = "set"
    static let delete = "delete"
    static let planned = "planned"
    static let state = "watchState"
}
