import SwiftUI


struct AttachmentThumb: View {
    let file: String
    let size: CGFloat


    var body: some View {
        Group {
            if let image = AttachmentStore.image(named: file) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(.tertiarySystemFill)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
