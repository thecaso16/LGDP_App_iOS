//
//  ProfileViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 18/12/25.
//

import UIKit

class ProfileViewController: UIViewController {

    
    @IBOutlet weak var nombresLabel: UILabel!
    @IBOutlet weak var apellidosLabel: UILabel!
    @IBOutlet weak var dniLabel: UILabel!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var rolLabel: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        if let usuario = SessionManager.shared.usuarioActual {
                nombresLabel.text = usuario.nombres
                apellidosLabel.text = usuario.apellidos
                dniLabel.text = usuario.dni
                emailLabel.text = usuario.email
                rolLabel.text = usuario.rol.rawValue
            }
    }
    
    @IBAction func cerrarSesion(_ sender: Any) {
        cerrarSesionYVolverAlLogin()
    }
    
}
