import Foundation

struct RunUndo {
    var steps: [UndoStep] = []
    var changes = 0
    var notUndoable = 0
    var summary: String?
    var isFinished = false
}
