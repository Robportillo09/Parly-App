//
//  SignUpView.swift
//  Parly
//
//  Created by Robert Portillo on 10/29/25.
//
import SwiftUI

struct SignUpView: View {
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    
    var body: some View {
        
        Text("Create Account")
            .font(.largeTitle.bold())
            .padding(.bottom, 40)
        
        Text("Join Parly Golf and start tracking your game")
            .padding(.top, -40)

        
        VStack(alignment: .leading, spacing: 8){
            Text("Full Name")
                .font(Font.subheadline.bold())
                .foregroundColor(.primary)
            
            TextField("Jordan Smith", text: $fullName)
                .textInputAutocapitalization(.words)
                .disableAutocorrection(true)
                .padding()
                .background(Color(.secondarySystemBackground)
                    .cornerRadius(8))
            
            Text("Email Address")
                .font(Font.subheadline.bold())
                .foregroundColor(.primary)
            
            TextField("jodansmith@gmail.com", text: $email)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .padding()
                .background(Color(.secondarySystemBackground)
                    .cornerRadius(8))
            
            Text("Password")
                .font(Font.subheadline.bold())
                .foregroundColor(.primary)
            
            SecureField("Password", text: $password)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .padding()
                .background(Color(.secondarySystemBackground)
                    .cornerRadius(8))
            
            Text("Confirm Password")
                .font(Font.subheadline.bold())
                .foregroundColor(.primary)
            
            SecureField("Confirm Password", text: $confirmPassword)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .padding()
                .background(Color(.secondarySystemBackground)
                    .cornerRadius(8))
            
            VStack(alignment: .leading, spacing: 6){
                Text("Password must contain:")
                    .font(Font.subheadline.bold())
                
                Text("• At least 8 characters")
                Text("• At least 1 uppercase character")
                Text("• At least 1 lowercase character")
                Text("• At least 1 number")
                
            }
            
            .padding()
            .frame(maxWidth: .infinity, alignment: .init(horizontal: .leading, vertical: .top))
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .offset(y: 20)
            
            Button(action: {
                let isValid = !fullName.isEmpty && !email.isEmpty && !password.isEmpty && password == confirmPassword
                if isValid {
                    // TODO: Handle sign up action
                } else {
                    // TODO: Show validation error
                }
            }) {
                Text("Create Account")
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.black)
                    .cornerRadius(10)
                    .padding(10)
                    .offset(y: 20)
            }

             Text("By creating an account, you agree to our Terms of Service and Privacy Policy")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 25)
                
                
        }
        .padding(.horizontal)
        .offset(y: 5)
        
    }
}

#Preview {
    SignUpView()
}
