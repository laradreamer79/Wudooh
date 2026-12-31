import SwiftUI
import PhotosUI
import AVFoundation
import Photos

struct CameraView: View {
    @State private var viewModel = CameraViewModel()
    @State private var history = RecentViewModel()
    @State private var selectedItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showAlbum = false
    @State private var showDenied = false
    @State private var photoData: Data?
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                WuduhAvatarView(history: history)
                    .overlay(alignment: .top) {
                        NavigationLink {
                            LabelAvatarView(id: 900)
                                .navigationTitle("أهلاً بك 👋")
                                .navigationBarTitleDisplayMode(.inline)
                        } label: {
                            Text("أهلاً بك 👋")
                                .font(.headline)
                                .frame(minHeight: 44)
                        }
                        .tint(Color("WudoohSecondaryColor"))
                    }

                VStack(spacing: 12) {
                    Button("فتح الكاميرا", systemImage: "camera.fill") {
                        Task { await openCamera() }
                    }
                    .buttonStyle(HomeActionStyle(primary: true))

                    Button("اختيار من الألبوم", systemImage: "photo.on.rectangle") {
                        Task { await openAlbum() }
                    }
                    .buttonStyle(HomeActionStyle(primary: false))
                }
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("WudoohPrimaryColor").ignoresSafeArea())
            .disabled(viewModel.isScanning)
            .overlay {
                if viewModel.isScanning {
                    ProgressView("جاري المسح...")
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .fullScreenCover(isPresented: $showCamera, onDismiss: {
                guard let data = photoData else { return }
                photoData = nil
                Task { await viewModel.scan(data) }
            }) {
                CameraPicker(photoData: $photoData)
                    .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showAlbum, selection: $selectedItem, matching: .images)
            .onChange(of: selectedItem) {
                Task {
                    if let data = try? await selectedItem?.loadTransferable(type: Data.self) {
                        await viewModel.scan(data)
                    }
                    selectedItem = nil
                }
            }
            .onChange(of: viewModel.showTranslation) { _, isShowing in
                if isShowing {
                    history.add(viewModel.text, image: viewModel.image)
                }
            }
            .navigationDestination(isPresented: $viewModel.showTranslation) {
                if let image = viewModel.image {
                    TranslationView(image: image, text: viewModel.text, history: history)
                }
            }
            .alert("لايوجد نص في الصورة", isPresented: $viewModel.showError) {
                Button("حاول مرة اخرى", role: .cancel) {}
            }
            .alert("لايوجد إذن", isPresented: $showDenied) {
                Button("افتح الإعدادات") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                Button("إلغاء", role: .cancel) {}
            } message: {
                Text("قم بتفعيل الإذن للوصول الى الكاميرا من الإعدادات.")
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func openCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
        if await AVCaptureDevice.requestAccess(for: .video) {
            showCamera = true
        } else {
            showDenied = true
        }
    }

    private func openAlbum() async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if status == .authorized || status == .limited {
            showAlbum = true
        } else {
            showDenied = true
        }
    }
}

// كاميرا آبل داخل SwiftUI
struct CameraPicker: UIViewControllerRepresentable {
    @Binding var photoData: Data?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            parent.photoData = image?.jpegData(compressionQuality: 0.9)
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    CameraView()
        .environment(\.layoutDirection, .rightToLeft)
}

private struct HomeActionStyle: ButtonStyle {
    let primary: Bool
    private let orange = Color("WudoohSecondaryColor")

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: 200, minHeight: 52)
            .foregroundStyle(primary ? Color.white : orange)
            .background(primary ? orange : Color(red: 1, green: 0.88, blue: 0.82),
                        in: RoundedRectangle(cornerRadius: 20))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
