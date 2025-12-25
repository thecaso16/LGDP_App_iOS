//
//  SwiftUIView.swift
//  LGDP_app_ios
//
//  Created by DAMII on 10/12/25.
//

import SwiftUI

struct SwiftUIView: View {
    var body: some View {
        Text(/*@START_MENU_TOKEN@*/"Hello, World!"/*@END_MENU_TOKEN@*/)
    }
}

#Preview {
    SwiftUIView()
}

struct LoginView: View {
    var body: some View {
        VStack {
            Text("Login").font(.largeTitle)
            TextField("Usuario", text: .constant(""))
                .textFieldStyle(RoundedBorderTextFieldStyle())
            SecureField("Contraseña", text: .constant(""))
            Button("Entrar") {}
        }
        .padding()
    }
}
#Preview {
    LoginView()
}
