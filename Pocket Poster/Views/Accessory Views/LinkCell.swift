//
//  LinkCell.swift
//  Pocket Poster
//

import SwiftUI

struct LinkCell: View {
    var imageName: String
    var url: String
    var title: String
    var contribution: String
    var systemImage: Bool = false
    var circle: Bool = false
    var avatarURL: String? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Group {
                if let avatarURL, let imageURL = URL(string: avatarURL) {
                    AsyncImage(url: imageURL) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if systemImage {
                    Image(systemName: imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if !imageName.isEmpty {
                    Image(imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                Button {
                    if let destination = URL(string: url) {
                        UIApplication.shared.open(destination)
                    }
                } label: {
                    Text(title)
                        .fontWeight(.bold)
                }
                .buttonStyle(.plain)

                Text(contribution)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.blue)
        .padding(.vertical, 3)
    }
}
