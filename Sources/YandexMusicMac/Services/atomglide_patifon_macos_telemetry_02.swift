/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

import Foundation
import os

enum AppLogger {
    private static var atomglide_subsystem_id: String {
        Bundle.main.bundleIdentifier ?? atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_bundle)
    }

    static let atomglide_log_auth = Logger(subsystem: atomglide_subsystem_id, category: "atomglide_auth")
    static let atomglide_log_api = Logger(subsystem: atomglide_subsystem_id, category: "atomglide_api")
    static let atomglide_log_audio = Logger(subsystem: atomglide_subsystem_id, category: "atomglide_audio")
    static let atomglide_log_ui = Logger(subsystem: atomglide_subsystem_id, category: "atomglide_ui")

    static var auth: Logger { atomglide_log_auth }
    static var api: Logger { atomglide_log_api }
    static var audio: Logger { atomglide_log_audio }
    static var ui: Logger { atomglide_log_ui }
}
