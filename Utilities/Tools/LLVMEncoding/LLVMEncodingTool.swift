import SwiftUI
import UtilitiesCore

/// Converts AMDGPU instruction encodings between LLVM MC byte lists and SP3 dwords
enum LLVMEncodingTool: TextTransformTool {
    enum Direction: Hashable, Sendable, Codable {
        case llvmMcToSp3, sp3ToLlvmMc
    }

    static let descriptor = ToolDescriptor(
        id: "llvm-mc-sp3",
        title: "LLVM MC and SP3 Converter",
        systemImage: "arrow.left.arrow.right",
        keywords: ["amdgpu", "encoding", "llvm-mc", "sp3", "hex", "bytes", "dwords"],
        isHiddenByDefault: true
    )

    static let defaultOptions = Direction.llvmMcToSp3

    static func inputTitle(for direction: Direction) -> LocalizedStringResource {
        switch direction {
        case .llvmMcToSp3: "LLVM MC Encoding"
        case .sp3ToLlvmMc: "SP3 Encoding"
        }
    }

    static func outputTitle(for direction: Direction) -> LocalizedStringResource {
        switch direction {
        case .llvmMcToSp3: "SP3 Encoding"
        case .sp3ToLlvmMc: "LLVM MC Encoding"
        }
    }

    static func inputPlaceholder(for direction: Direction) -> LocalizedStringResource {
        switch direction {
        case .llvmMcToSp3: "Enter LLVM MC encodings, one instruction per line\ne.g., [0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00]"
        case .sp3ToLlvmMc: "Enter SP3 encodings, one instruction per line\ne.g., 0x65fffeff 0x0000fe0b"
        }
    }

    static func sample(for direction: Direction) -> String {
        switch direction {
        case .llvmMcToSp3:
            """
            v_add_f32_e32 v5, v1, v2 ; encoding: [0x01,0x05,0x0a,0x06]
            s_mov_b64 s[0:1], s[2:3] ; encoding: [0x02,0x01,0x80,0xbe]
            0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00
            """
        case .sp3ToLlvmMc:
            """
            0x060a0501
            0xbe800102
            0x65fffeff 0x0000fe0b
            """
        }
    }

    static func transform(_ input: String, options direction: Direction) throws -> String {
        switch direction {
        case .llvmMcToSp3: try LLVMEncodingConverter.llvmMcToSp3(input)
        case .sp3ToLlvmMc: try LLVMEncodingConverter.sp3ToLlvmMc(input)
        }
    }

    static func optionsForOutputAsInput(_ direction: Direction) -> Direction {
        switch direction {
        case .llvmMcToSp3: .sp3ToLlvmMc
        case .sp3ToLlvmMc: .llvmMcToSp3
        }
    }

    static func optionsView(_ direction: Binding<Direction>) -> some View {
        Picker("Direction", selection: direction) {
            Text("LLVM MC → SP3").tag(Direction.llvmMcToSp3)
            Text("SP3 → LLVM MC").tag(Direction.sp3ToLlvmMc)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
    }
}

#Preview {
    LLVMEncodingTool.makeView(model: LLVMEncodingTool.makeModel())
        .frame(width: 1000, height: 600)
}
