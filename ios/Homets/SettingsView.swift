import SwiftUI
import UIKit

struct SettingsView: View {
    let store: WorkoutStore
    let purchases: PurchaseService
    let close: () -> Void
    @AppStorage("homets.settings.sort") private var listSort = "default"
    @AppStorage("homets.icloud") private var icloud = false
    @State private var draft: AppSettings
    @State private var search = ""
    @AppStorage("homets.haptics") private var haptics = true
    @AppStorage("homets.language") private var language = "ko"
    @State private var category = "전체"
    @State private var showPremium = false
    @State private var showDiscard = false
    @State private var showAddExercise = false
    @State private var exportingBackup = false
    @State private var importingBackup = false
    @State private var backupMessage: String?
    @State private var pendingRestore: StoredData?
    @State private var confirmRestore = false

    init(store: WorkoutStore, purchases: PurchaseService, close: @escaping () -> Void) {
        self.store = store; self.purchases = purchases; self.close = close
        _draft = State(initialValue: store.data.settings)
    }

    private let categories = ["전체", "운동기구", "맨몸 운동", "프리웨이트", "유산소"]
    private var changed: Bool { draft != store.data.settings }
    private var filtered: [Exercise] {
        let list = store.exercises.filter { exercise in
            (category == "전체" || exercise.group.contains(category)) &&
            (search.isEmpty || exercise.name.localizedCaseInsensitiveContains(search) || exercise.group.localizedCaseInsensitiveContains(search))
        }
        switch listSort {
        case "name": return list.sorted { $0.localizedName.localizedStandardCompare($1.localizedName) == .orderedAscending }
        case "group": return list.sorted { ($0.localizedGroup, $0.localizedName) < ($1.localizedGroup, $1.localizedName) }
        default: return list
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(HometsStyle.strongBorder).frame(width: 38, height: 5).padding(.top, 11).padding(.bottom, 25)
            ScrollView {
                VStack(spacing: 0) {
                    header
                    preferences
                    libraryTools
                    exerciseList
                }
            }
            footer
        }
        .background(HometsStyle.background)
        .foregroundStyle(HometsStyle.ink)
        .interactiveDismissDisabled(changed)
        .confirmationDialog(tr("저장하지 않은 변경사항을 취소할까요?"), isPresented: $showDiscard) {
            Button(tr("변경사항 취소"), role: .destructive) { draft = store.data.settings; close() }
            Button(tr("계속 편집"), role: .cancel) {}
        }
        .confirmationDialog(language == "en" ? "Replace all current records with this backup?" : "현재 모든 기록을 이 백업으로 교체할까요?", isPresented: $confirmRestore) {
            Button(language == "en" ? "Replace records" : "기록 교체", role: .destructive) {
                guard let restored = pendingRestore else { return }
                if let safety = try? JSONEncoder().encode(store.data) { UserDefaults.standard.set(safety, forKey: "homets.preImportBackup") }
                store.replace(with: restored); draft = restored.settings; pendingRestore = nil
                backupMessage = language == "en" ? "Backup restored." : "백업을 복원했습니다."
            }
            Button(tr("취소"), role: .cancel) { pendingRestore = nil }
        }
        .sheet(isPresented: $showPremium) { PremiumView(purchases: purchases) }
        .sheet(isPresented: $showAddExercise) { AddExerciseView(store: store) }
        .alert("HOMETS", isPresented: Binding(get: { purchases.errorMessage != nil }, set: { if !$0 { purchases.errorMessage = nil } })) {
            Button(tr("확인")) { purchases.errorMessage = nil }
        } message: { Text(purchases.errorMessage ?? "") }
        .alert("HOMETS", isPresented: Binding(get: { backupMessage != nil }, set: { if !$0 { backupMessage = nil } })) {
            Button(tr("확인")) { backupMessage = nil }
        } message: { Text(backupMessage ?? "") }
        .fileExporter(isPresented: $exportingBackup, document: HometsBackupDocument(data: store.data), contentType: .json, defaultFilename: "HOMETS-backup") { result in
            if case .failure(let error) = result { backupMessage = error.localizedDescription }
        }
        .fileImporter(isPresented: $importingBackup, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                let raw = try Data(contentsOf: url); guard raw.count <= 10 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                pendingRestore = try JSONDecoder().decode(StoredData.self, from: raw); confirmRestore = true
            } catch { backupMessage = error.localizedDescription }
        }
        .onChange(of: icloud) { _, enabled in if enabled { store.syncCloud() } }
        .onChange(of: store.data.settings) { old, new in if draft == old { draft = new } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("환경설정 · 운동 루틴")).font(.title2.weight(.semibold))
            Text(tr("기록할 운동을 모두 확인하고 선택하세요.")).font(.subheadline).foregroundStyle(HometsStyle.text2)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20).padding(.bottom, 10)
    }

    /// HIG 그룹형 목록: 작은 제목 + 둥근 카드 + 아래 보조 설명.
    private func group<C: View>(_ title: String, footer: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(tr(title)).font(.footnote).textCase(.uppercase).foregroundStyle(HometsStyle.text2).padding(.leading, 16)
            VStack(spacing: 0) { content() }
                .padding(.horizontal, 16)
                .background(HometsStyle.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(HometsStyle.border))
            if let footer { Text(footer).font(.footnote).foregroundStyle(HometsStyle.text2).padding(.horizontal, 16).fixedSize(horizontal: false, vertical: true) }
        }.padding(.horizontal, 20).padding(.vertical, 10)
    }

    private func row<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content().frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
    }

    private func actionRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack { Label(title, systemImage: icon); Spacer(); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(HometsStyle.text3) }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(Rectangle())
        }.foregroundStyle(HometsStyle.blue)
    }

    private var iCloudFooter: String {
        tr(store.cloudTooLarge ? "기록이 iCloud 저장 한도(1MB)를 넘어 올리지 못했습니다. JSON 백업을 사용하세요." : FileManager.default.ubiquityIdentityToken == nil && icloud ? "iPhone 설정에서 iCloud에 로그인하면 동기화됩니다." : "같은 Apple 계정의 기기끼리 운동 기록과 루틴을 동기화합니다.")
    }

    private var preferences: some View {
        VStack(spacing: 0) {
            group("일반", footer: tr("목표 횟수는 최근 3세트의 평균입니다.")) {
                row { HStack {
                    Text(tr("Language / 언어"))
                    Spacer()
                    Picker("", selection: $language) { Text("English").tag("en"); Text("한국어").tag("ko") }.labelsHidden().tint(HometsStyle.blue)
                } }
                Divider()
                row { Toggle(tr("화면 자동 꺼짐 방지"), isOn: $draft.keepAwake).tint(HometsStyle.blue) }
                Divider()
                row { Toggle(tr("휴식 종료 소리 알림"), isOn: $draft.timerSound).tint(HometsStyle.blue) }
                Divider()
                row { Stepper(language == "en" ? "Default rest  \(draft.defaultRestSeconds)s" : "기본 휴식 시간  \(draft.defaultRestSeconds)초", value: $draft.defaultRestSeconds, in: 10...3600, step: 10) }
            }
            group("동기화 및 백업", footer: iCloudFooter) {
                row { Toggle(tr("iCloud 동기화"), isOn: $icloud).tint(HometsStyle.blue) }
                Divider()
                actionRow(tr("JSON 백업 내보내기"), icon: "square.and.arrow.up") { exportingBackup = true }
                Divider()
                actionRow(tr("JSON 백업 가져오기"), icon: "square.and.arrow.down") { importingBackup = true }
                if let safety = UserDefaults.standard.data(forKey: "homets.preImportBackup") {
                    Divider()
                    actionRow(language == "en" ? "Restore pre-import backup" : "가져오기 전 백업 복원", icon: "arrow.uturn.backward") {
                        if let restored = try? JSONDecoder().decode(StoredData.self, from: safety) { pendingRestore = restored; confirmRestore = true }
                    }
                }
            }
            group("알림", footer: tr("화면이 꺼져 있어도 휴식 알림을 받으려면 iPhone 설정에서 HOMETS 알림과 사운드를 허용하세요.")) {
                row { Toggle(tr("횟수 버튼 진동 / Rep haptics"), isOn: $haptics).tint(HometsStyle.blue) }
                Divider()
                actionRow(tr("알림 설정 / Notification settings"), icon: "bell.badge") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                }
            }
            group("정보") {
                row { Link(destination: URL(string: "https://outinletter.github.io/privacy-policy/homets.html")!) {
                    HStack { Label(tr("개인정보 처리방침"), systemImage: "hand.raised"); Spacer(); Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).foregroundStyle(HometsStyle.text3) }
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(Rectangle())
                }.foregroundStyle(HometsStyle.blue) }
            }
        }.padding(.vertical, 4)
    }

    private var libraryTools: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("운동 선택")).font(.footnote).textCase(.uppercase).foregroundStyle(HometsStyle.text2).padding(.leading, 16)
            Text(language == "en" ? "\(draft.activeExerciseIDs.count) selected · \(store.exercises.count) available" : "\(draft.activeExerciseIDs.count)개 선택 · 전체 \(store.exercises.count)개").font(.subheadline.weight(.semibold)).padding(.leading, 16)
            Text(tr(purchases.isPremium ? "Premium · 운동 종류 제한 없음" : "무료는 10가지 운동까지 선택할 수 있습니다.")).font(.footnote).foregroundStyle(HometsStyle.text2).padding(.leading, 16)
            if !purchases.isPremium {
                Button(tr("Premium 구매")) { showPremium = true }
                    .font(.body.weight(.semibold)).foregroundStyle(HometsStyle.blue)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(HometsStyle.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(HometsStyle.border))
            }
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(HometsStyle.text3)
                TextField(tr("운동 또는 근육 검색"), text: $search).font(HometsStyle.font(16))
            }.padding(.horizontal, 12).frame(height: 44).background(HometsStyle.input, in: RoundedRectangle(cornerRadius: 11))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(categories, id: \.self) { item in
                        Button(tr(item)) { category = item }.font(HometsStyle.font(14, item == category ? .semibold : .regular))
                            .foregroundStyle(item == category ? HometsStyle.blue : HometsStyle.text2)
                            .padding(.horizontal, 12).frame(minHeight: 44)
                            .background(item == category ? HometsStyle.selected : HometsStyle.surface, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(item == category ? HometsStyle.blue.opacity(0.55) : HometsStyle.border))
                    }
                }
            }
            Picker(tr("정렬"), selection: $listSort) {
                Text(tr("기본 순서")).tag("default")
                Text(tr("이름순")).tag("name")
                Text(tr("분류순")).tag("group")
            }.pickerStyle(.segmented)
            Button { showAddExercise = true } label: {
                HStack { Label(tr("운동 직접 추가 / Add exercise"), systemImage: "plus.circle.fill"); Spacer() }
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).padding(.horizontal, 16).contentShape(Rectangle())
            }.foregroundStyle(HometsStyle.blue)
                .background(HometsStyle.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(HometsStyle.border))
        }.padding(.horizontal, 20).padding(.vertical, 10)
    }

    private var exerciseList: some View {
        LazyVStack(spacing: 0) {
            ForEach(filtered) { exercise in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(exercise.localizedName).font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(language == "en" ? "\(exercise.localizedGroup) · \(exercise.defaultTarget)\(exercise.tracking == .seconds ? "s" : " reps") per set" : "\(exercise.localizedGroup) · \(exercise.defaultTarget)\(exercise.tracking == .seconds ? "초" : "회") / 세트").font(.footnote).foregroundStyle(HometsStyle.text2).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer()
                    Toggle(exercise.localizedName, isOn: selectionBinding(exercise.id)).labelsHidden().tint(HometsStyle.blue)
                }.frame(minHeight: 56).overlay(alignment: .bottom) { Divider() }
            }
        }.padding(.horizontal, 16)
            .background(HometsStyle.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(HometsStyle.border))
            .padding(.horizontal, 20).padding(.bottom, 16)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Button(tr("취소")) { changed ? (showDiscard = true) : close() }
                    .foregroundStyle(HometsStyle.ink).frame(maxWidth: .infinity, minHeight: 50).background(HometsStyle.input, in: RoundedRectangle(cornerRadius: 12))
                Button(tr("루틴 적용")) { store.apply(settings: draft); UINotificationFeedbackGenerator().notificationOccurred(.success); close() }
                    .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 50).background(HometsStyle.blue, in: RoundedRectangle(cornerRadius: 12))
            }.font(HometsStyle.font(16, .semibold))
        }.padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 8).background(HometsStyle.surfaceRaised).overlay(alignment: .top) { Rectangle().fill(HometsStyle.border).frame(height: 1) }
    }

    private func selectionBinding(_ id: String) -> Binding<Bool> {
        Binding(get: { draft.activeExerciseIDs.contains(id) }, set: { enabled in
            if enabled {
                guard purchases.isPremium || draft.activeExerciseIDs.count < 10 else { showPremium = true; return }
                draft.activeExerciseIDs.append(id)
            } else { draft.activeExerciseIDs.removeAll { $0 == id } }
        })
    }
}

struct PremiumView: View {
    let purchases: PurchaseService
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack { VStack(spacing: 22) {
            Image(systemName: "crown.fill").font(.system(size: 54)).foregroundStyle(.yellow)
            Text("HOMETS Premium").font(HometsStyle.font(30, .bold))
            Text(tr("10가지를 초과해 원하는 운동을 제한 없이 선택하세요.")).multilineTextAlignment(.center).foregroundStyle(HometsStyle.text2)
            VStack(alignment: .leading, spacing: 8) {
                Label(tr("운동 종목 무제한 선택"), systemImage: "checkmark.circle.fill")
                Label(tr("전체 운동 기록 및 통계 이용"), systemImage: "checkmark.circle.fill")
                Label(tr("운동별 개인 기록과 최근 4주 추세"), systemImage: "checkmark.circle.fill")
            }.font(HometsStyle.font(14)).foregroundStyle(HometsStyle.text2).frame(maxWidth: .infinity, alignment: .leading)
            Button(UserDefaults.standard.string(forKey: "homets.language") == "en" ? "Premium \(purchases.priceText) one-time purchase" : "Premium \(purchases.priceText) 1회 구매") { Task { await purchases.purchase(); if purchases.isPremium { dismiss() } } }.buttonStyle(.borderedProminent).disabled(purchases.isBusy)
            Text(tr("Premium은 자동 갱신되지 않는 1회 구매이며, 운동 종목 무제한 선택과 전체 통계를 계속 이용할 수 있습니다."))
                .font(HometsStyle.font(12)).foregroundStyle(HometsStyle.text2).multilineTextAlignment(.center)
            Button(tr("구매 복원")) { Task { await purchases.restore(); if purchases.isPremium { dismiss() } } }.disabled(purchases.isBusy)
            HStack(spacing: 18) {
                Link(tr("개인정보 처리방침"), destination: URL(string: "https://outinletter.github.io/privacy-policy/homets.html")!)
                Link(tr("이용약관"), destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            }.font(HometsStyle.font(12, .semibold)).foregroundStyle(HometsStyle.blue)
            Spacer()
        }.padding(24).toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("닫기")) { dismiss() } } } }
    }
}

private struct AddExerciseView: View {
    let store: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var tracking = Exercise.Tracking.repetitions
    var body: some View {
        NavigationStack { Form {
            TextField(tr("운동 이름"), text: $name)
            Picker(tr("기록 방식"), selection: $tracking) { Text(tr("횟수")).tag(Exercise.Tracking.repetitions); Text(tr("시간(초)")).tag(Exercise.Tracking.seconds); Text(tr("거리·시간")).tag(Exercise.Tracking.cardio) }
        }.navigationTitle(tr("운동 추가")).toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(tr("취소")) { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button(tr("추가")) { store.addExercise(name: name.trimmingCharacters(in: .whitespacesAndNewlines), tracking: tracking); dismiss() }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
        } }
    }
}
