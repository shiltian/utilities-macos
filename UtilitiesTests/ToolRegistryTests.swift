import Testing
@testable import Utilities

@MainActor
struct ToolRegistryTests {

    @Test func idsStayTheSame() {
        // Saved window state refers to tools by ID.
        #expect(ToolRegistry.tools.map { $0.descriptor.id } == ["markdown-preview", "text-wrap", "normalize-text", "llvm-mc-sp3"])
    }

    @Test func samplesConvert() throws {
        #expect(try !convertedSample(NormalizeTextTool.self, options: NoOptions()).isEmpty)
        #expect(try !convertedSample(TextWrapTool.self, options: .init(mode: .wrap)).isEmpty)
        #expect(try !convertedSample(TextWrapTool.self, options: .init(mode: .unwrap)).isEmpty)
        #expect(try convertedSample(LLVMEncodingTool.self, options: .llvmMcToSp3) == LLVMEncodingTool.sample(for: .sp3ToLlvmMc))
        #expect(try !convertedSample(LLVMEncodingTool.self, options: .sp3ToLlvmMc).isEmpty)
    }

    @Test func searchMatchesTitlesAndKeywords() {
        let descriptor = LLVMEncodingTool.descriptor
        #expect(descriptor.matches(""))
        #expect(descriptor.matches("sp3"))
        #expect(descriptor.matches("AMDGPU"))
        #expect(!descriptor.matches("markdown"))
    }

    @Test func hidesExperimentalTools() {
        let standard = ToolRegistry.descriptors(includingExperimental: false).map(\.id)
        #expect(!standard.contains(LLVMEncodingTool.descriptor.id))
        #expect(ToolRegistry.descriptors(includingExperimental: true).count == ToolRegistry.tools.count)
    }

    private func convertedSample<T: TextTransformTool>(_ tool: T.Type, options: T.Options) throws -> String {
        try T.transform(T.sample(for: options), options: options)
    }
}
