import Foundation
enum LidHelperPolicy {
    // Deliberate release gate. The dev build does not borrow a private signing identity.
    static let teamID = "UNCONFIGURED"
    static let service = "in.nightpocket.macos.beta.closedlid"
    static let plist = "in.nightpocket.macos.beta.closedlid.plist"
    static var configured:Bool { teamID.count == 10 && teamID.allSatisfy{$0.isASCII && ($0.isUppercase || $0.isNumber)} }
    static var appRequirement:String { #"anchor apple generic and identifier "in.nightpocket.macos.beta" and certificate leaf[subject.OU] = "\#(teamID)""# }
    static var helperRequirement:String { #"anchor apple generic and identifier "in.nightpocket.macos.beta.closedlid" and certificate leaf[subject.OU] = "\#(teamID)""# }
}
@objc protocol ClosedLidServiceProtocol {
    func begin(seconds:Int,reply:@escaping(Bool,String)->Void)
    func heartbeat(reply:@escaping(Bool,String)->Void)
    func end(reply:@escaping(Bool,String)->Void)
    func status(reply:@escaping(Bool,String)->Void)
}

