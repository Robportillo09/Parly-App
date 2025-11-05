//
//  LoginScreen.swift
//  Parly
//
//  Created by Robert Portillo on 10/29/25.
//

import SwiftUI

struct LoginScreen: View {
    @State private var emailInput = ""
    @State private var passwordInput = ""
    @State private var showingInvalidEmailAlert: Bool = false

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = #"[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}"#
        let emailPred = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Text("Parly")
                    .font(.system(size: 75, weight: .bold))
                    .bold()
                    .padding(.bottom, 40)

                Text("Create an account")
                    .font(.system(size: 20, weight: .bold))
                    .padding(.top, 8)

                Text("Enter your email to sign up for this app")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)

                TextField("Email", text: $emailInput)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled(true)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)

                SecureField("Password", text: $passwordInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)

                Button(action: {
                    if isValidEmail(emailInput) {
                        // TODO: Handle login action
                    } else {
                        showingInvalidEmailAlert = true
                    }
                }) {
                    Text("Login")
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.black)
                        .cornerRadius(10)
                }
                .padding(.top, 8)

                // You can add more content below as needed
                // For example, a separator or alternative sign-in options
                // Text("Or").font(.system(size: 15, weight: .semibold))
                Text("By clicking continue, you agree to our Terms of service and Privacy Policy")
                    .font(.system(size: 13, weight: .light))
                    .multilineTextAlignment(.center)
                    .padding(.top, 16)
                .alert("Invalid Email", isPresented: $showingInvalidEmailAlert) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text("Please enter a valid email address.")
                }
                HStack(spacing: 4) {
                    Text("Don't have an account?")
                    NavigationLink(destination: SignUpView()) {
                        Text("Sign up")
                            .fontWeight(.semibold)
                            .underline(false)
                    }
                }
                .font(.system(size: 13, weight: .light))
                .padding(.top, 70)
            }
            .padding()
        }
    }
}

#Preview {
    LoginScreen()
}
