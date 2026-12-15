import Foundation
@testable import SenpaiSpin
import SwiftUI
import Testing
import UIKit

/// 同梱の書体（Zen Maru Gothic）が `.app` に入って登録され、トークンがそのフェイスを返す。
/// 登録はビルドした `.app` の Info.plist（`UIAppFonts`）で見る。
struct AppFontTests {
    private static func infoPlist() throws -> [String: Any] {
        let data = try Data(contentsOf: Bundle.main.bundleURL.appendingPathComponent("Info.plist"))
        return try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    @Test("UIAppFontsに同梱した3つのファイルがある") func appFontsListsBundledFaces() throws {
        let fonts = try #require(try Self.infoPlist()["UIAppFonts"] as? [String])
        #expect(Set(fonts) == Set(AppFont.Face.allCases.map(\.fileName)))
        #expect(fonts.count == AppFont.Face.allCases.count)
    }

    @Test("フォントのファイルがバンドルにある", arguments: AppFont.Face.allCases)
    func fontFileIsBundled(face: AppFont.Face) {
        let url = Bundle.main.bundleURL.appendingPathComponent(face.fileName)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test("PostScript名で読める", arguments: AppFont.Face.allCases)
    func loadsByPostScriptName(face: AppFont.Face) throws {
        let font = try #require(UIFont(name: face.postScriptName, size: 17))
        #expect(font.fontName == face.postScriptName)
        #expect(font.familyName == AppFont.familyName)
    }

    @Test("ライセンス文がバンドルにある") func licenseIsBundled() {
        #expect(Bundle.main.url(forResource: AppFont.licenseResource, withExtension: AppFont.licenseExtension) != nil)
    }

    @Test(
        "太さからフェイスを選ぶ",
        arguments: [
            (Font.Weight.ultraLight, AppFont.Face.regular),
            (.thin, .regular),
            (.light, .regular),
            (.regular, .regular),
            (.medium, .bold),
            (.semibold, .bold),
            (.bold, .bold),
            (.heavy, .black),
            (.black, .black)
        ]
    )
    func faceForWeight(weight: Font.Weight, face: AppFont.Face) {
        #expect(AppFont.face(for: weight) == face)
    }

    @Test("見出しのスタイルだけ既定の太さがsemibold") func headlineDefaultsToSemibold() {
        #expect(AppFont.defaultWeight(for: .headline) == .semibold)
        #expect(AppFont.face(for: AppFont.defaultWeight(for: .headline)) == .bold)
        let others: [Font.TextStyle] = [
            .largeTitle, .title, .title2, .title3, .body, .callout, .subheadline, .footnote, .caption, .caption2
        ]
        for style in others {
            #expect(AppFont.defaultWeight(for: style) == .regular)
        }
    }

    @Test("UIKitで描く文字は同梱の書体になる") func uiFontUsesBundledFace() {
        #expect(Theme.Typography.uiFont(size: 20, weight: .bold).fontName == AppFont.Face.bold.postScriptName)
        #expect(Theme.Typography.uiFont(size: 20, weight: .black).fontName == AppFont.Face.black.postScriptName)
        #expect(Theme.Typography.uiFont(size: 20).fontName == AppFont.Face.regular.postScriptName)
    }

    @Test("テキストスタイルの既定の大きさはシステムの値") func defaultSizeMatchesSystem() {
        #expect(Theme.Typography.defaultSize(for: .body) == 17)
        #expect(Theme.Typography.defaultSize(for: .largeTitle) == 34)
        #expect(Theme.Typography.defaultSize(for: .footnote) == 13)
    }
}
