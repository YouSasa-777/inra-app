import SwiftUI

enum ProfileAvatarTheme: String, CaseIterable, Identifiable, Codable {
    case lagoon
    case rose
    case violet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lagoon: return "湖水蓝"
        case .rose: return "霞光粉"
        case .violet: return "暮光紫"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .lagoon:
            return [
                Color(red: 0.25, green: 0.71, blue: 0.87),
                Color(red: 0.33, green: 0.47, blue: 0.91),
                Color(red: 0.62, green: 0.44, blue: 0.93),
            ]
        case .rose:
            return [
                Color(red: 0.98, green: 0.47, blue: 0.65),
                Color(red: 0.73, green: 0.45, blue: 0.91),
                Color(red: 0.47, green: 0.42, blue: 0.91),
            ]
        case .violet:
            return [
                Color(red: 0.56, green: 0.49, blue: 0.95),
                Color(red: 0.71, green: 0.41, blue: 0.90),
                Color(red: 0.94, green: 0.47, blue: 0.67),
            ]
        }
    }

    var ringColors: [Color] {
        switch self {
        case .lagoon:
            return [
                Color(red: 0.44, green: 0.86, blue: 0.96),
                Color(red: 0.68, green: 0.62, blue: 1.0),
                Color(red: 0.95, green: 0.65, blue: 0.88),
                Color(red: 0.44, green: 0.86, blue: 0.96),
            ]
        case .rose:
            return [
                Color(red: 1.0, green: 0.54, blue: 0.71),
                Color(red: 0.95, green: 0.69, blue: 0.56),
                Color(red: 0.74, green: 0.65, blue: 1.0),
                Color(red: 1.0, green: 0.54, blue: 0.71),
            ]
        case .violet:
            return [
                Color(red: 0.80, green: 0.66, blue: 1.0),
                Color(red: 0.97, green: 0.64, blue: 0.85),
                Color(red: 0.64, green: 0.57, blue: 1.0),
                Color(red: 0.80, green: 0.66, blue: 1.0),
            ]
        }
    }
}

enum ProfileSport: String, CaseIterable, Identifiable, Codable {
    case automatic
    case running
    case cycling
    case strength
    case walking
    case swimming
    case general

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "自动 · 跟随近期记录"
        case .running: return "跑步"
        case .cycling: return "骑行"
        case .strength: return "力量与体能"
        case .walking: return "步行与徒步"
        case .swimming: return "游泳"
        case .general: return "综合运动"
        }
    }
}

enum ProfileExperience: String, CaseIterable, Identifiable, Codable {
    case starting
    case regular
    case experienced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .starting: return "刚刚起步"
        case .regular: return "规律运动"
        case .experienced: return "长期保持"
        }
    }
}

/// Editable, local-first profile. Training load, FTP, health values and coach
/// plan are deliberately not duplicated here: those come from their live
/// stores; this type only holds what the user says about themselves.
struct UserProfile: Codable, Equatable {
    var displayName: String = "昊阳"
    var bio: String = "保持运动，也照顾自己。"
    var avatarTheme: ProfileAvatarTheme = .lagoon
    var primarySport: ProfileSport = .automatic
    var personalGoal: String = ""
    var weeklyActivityGoal: String = ""
    var experience: ProfileExperience = .regular

    var trimmedName: String {
        let value = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "我" : value
    }

    var initial: String {
        String(trimmedName.prefix(1))
    }

    var trimmedBio: String {
        let value = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "保持运动，也照顾自己。" : value
    }
}

enum UserProfileStore {
    private static let key = "inra.user.profile.v1"

    static func load() -> UserProfile {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(UserProfile.self, from: data) else {
            return UserProfile()
        }
        return value
    }

    static func save(_ profile: UserProfile) {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

struct ProfileAvatarView: View {
    let theme: ProfileAvatarTheme
    let initial: String
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: theme.ringColors, center: .center))
            Circle()
                .fill(Color.black.opacity(0.82))
                .padding(2.2)
            Circle()
                .fill(
                    LinearGradient(
                        colors: theme.gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .padding(4.8)
            Circle()
                .strokeBorder(Color.white.opacity(0.2), lineWidth: 0.7)
                .padding(8)
            Text(initial)
                .font(.inraSystem(size: size * 0.39, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: Color.black.opacity(0.2), radius: 6, y: 2)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("头像")
    }
}
