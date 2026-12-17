import AppKit

extension NSTextView {
    /// Replaces all text as a single undoable edit, keeping the selection where possible.
    ///
    /// Assigning `string` directly skips undo registration but leaves earlier undo actions in
    /// place; replaying them against the new text deletes the wrong characters or raises
    /// `NSRangeException`.
    func replaceAllText(with newText: String) {
        let selection = selectedRanges.map(\.rangeValue)

        if isEditable && allowsUndo {
            let fullRange = NSRange(location: 0, length: (string as NSString).length)
            breakUndoCoalescing()
            guard shouldChangeText(in: fullRange, replacementString: newText) else { return }
            replaceCharacters(in: fullRange, with: newText)
            didChangeText()
            breakUndoCoalescing()
        } else {
            string = newText
        }

        let length = (newText as NSString).length
        selectedRanges = selection.map { range in
            let location = min(range.location, length)
            return NSValue(range: NSRange(location: location, length: min(NSMaxRange(range), length) - location))
        }
    }
}
