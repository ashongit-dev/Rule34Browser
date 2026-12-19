enum PostNavigation {
    static func adjacentIndex(currentIndex: Int, itemCount: Int, offset: Int) -> Int? {
        guard itemCount > 0, (0..<itemCount).contains(currentIndex) else {
            return nil
        }
        let nextIndex = currentIndex + offset
        return (0..<itemCount).contains(nextIndex) ? nextIndex : nil
    }
}
