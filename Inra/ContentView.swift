import SwiftUI

struct ContentView: View {
    @State private var input = ""
    @State private var reply = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let service: DeepSeekService

    init(service: DeepSeekService = DeepSeekService()) {
        self.service = service
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                if !reply.isEmpty || isLoading || errorMessage != nil {
                    responseArea
                }

                Spacer(minLength: 0)

                HStack(alignment: .bottom, spacing: 12) {
                    TextField("输入消息…", text: $input, axis: .vertical)
                        .lineLimit(1...5)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isLoading)
                        .onSubmit(send)

                    Button("发送", action: send)
                        .buttonStyle(.borderedProminent)
                        .disabled(trimmedInput.isEmpty || isLoading)
                }
            }
            .padding()
            .navigationTitle("Inra")
        }
    }

    @ViewBuilder
    private var responseArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if isLoading {
                    ProgressView("正在思考…")
                } else if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                } else {
                    Text(reply)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func send() {
        let prompt = trimmedInput
        guard !prompt.isEmpty, !isLoading else { return }

        isLoading = true
        errorMessage = nil
        reply = ""

        Task { @MainActor in
            do {
                reply = try await service.send(prompt: prompt)
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}

#Preview {
    ContentView()
}
