//
//  LessonEditorView.swift
//  edum_front
//
//  Edit Lesson content
//

import SwiftUI

struct LessonEditorView: View {
    let courseId: Int
    let initialLesson: Lesson?
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = LessonEditorViewModel()
    
    @State private var title = ""
    @State private var contentType: ContentType = .article
    @State private var contentText = ""
    @State private var contentUrl = ""
    @State private var position: Int = 1
    @State private var isActive: Bool = true
    
    init(courseId: Int, lesson: Lesson?, onSave: @escaping () async -> Void) {
        self.courseId = courseId
        self.initialLesson = lesson
        self.onSave = onSave
    }
    
    private var isEditing: Bool {
        initialLesson != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Lesson Details") {
                    TextField("Title", text: $title)
                    Picker("Type", selection: $contentType) {
                        Text("Article").tag(ContentType.article)
                        Text("Video").tag(ContentType.video)
                        Text("File").tag(ContentType.file)
                    }
                    Stepper("Position: \(position)", value: $position)
                    Toggle("Active", isOn: $isActive)
                }
                
                Section("Content") {
                    if contentType == .article {
                        TextField("Text / Description", text: $contentText, axis: .vertical)
                            .lineLimit(5...10)
                    } else {
                        TextField("URL (Video/File)", text: $contentUrl)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                        
                        if contentType == .file {
                            TextField("Description (Optional)", text: $contentText)
                        }
                    }
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Lesson" : "New Lesson")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        Task {
                            let success = await viewModel.saveLesson(
                                courseId: courseId,
                                title: title,
                                contentType: contentType.rawValue,
                                contentText: contentText,
                                contentUrl: contentUrl,
                                position: position,
                                isActive: isActive
                            )
                            
                            if success {
                                await onSave()
                                dismiss()
                            }
                        }
                    }
                    .disabled(title.isEmpty || viewModel.loadingState.isLoading)
                }
            }
            .onAppear {
                viewModel.initialize(lesson: initialLesson)
                if let l = initialLesson {
                    title = l.title
                    contentType = l.lessonContentType
                    contentText = l.contentText ?? ""
                    contentUrl = l.contentUrl ?? ""
                    position = l.position
                    isActive = l.active
                }
            }
        }
    }

}
