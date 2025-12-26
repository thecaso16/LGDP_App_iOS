//
//  UIViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 19/12/25.
//

import UIKit
import FirebaseAuth

extension UIViewController {
    
    func mostrarAlerta(titulo: String, mensaje: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        let okAction = UIAlertAction(title: "OK", style: .default) { _ in
            // Si el usuario presiona OK, ejecutamos el código que pasamos
            completion?()
        }
        alert.addAction(okAction)
        present(alert, animated: true)
    }
    
    func cerrarSesionYVolverAlLogin() {
        do {
            try Auth.auth().signOut()
            SessionManager.shared.cerrarSesion()
            irAlLogin()
        } catch {
            mostrarAlerta(titulo: "Error", mensaje: "No se pudo cerrar sesión")
        }
    }
    
    func irAlLogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        if let sceneDelegate = UIApplication.shared.connectedScenes.first?.delegate as? SceneDelegate {
            sceneDelegate.window?.rootViewController = loginVC
            sceneDelegate.window?.makeKeyAndVisible()
        }
    }
}
