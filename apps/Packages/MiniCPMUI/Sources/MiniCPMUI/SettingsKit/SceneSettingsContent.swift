import MiniCPMCore
import SwiftUI

/// Shell-free Scene visibility toggles (default scene cannot be hidden).
public struct SceneSettingsContent: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        Form {
            Section {
                ForEach(SceneID.allCases) { scene in
                    Toggle(isOn: Binding {
                        !model.hiddenScenes.contains(scene)
                    } set: { shown in
                        if shown { model.hiddenScenes.remove(scene) } else { model.hiddenScenes.insert(scene) }
                    }) {
                        Text(MiniCPMCopy.sceneName(scene))
                        Text(MiniCPMCopy.sceneHint(scene))
                    }
                    .disabled(scene == model.prefs.defaultScene)
                }
            } footer: {
                Text(L("关闭后不再出现在新对话里，已有对话不受影响。默认场景不能关闭。"))
            }
        }
        .formStyle(.grouped)
    }
}
