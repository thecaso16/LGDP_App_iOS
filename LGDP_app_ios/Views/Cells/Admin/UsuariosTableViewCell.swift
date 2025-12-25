//
//  UsuariosTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 24/12/25.
//


import UIKit

class UsuariosTableViewCell: UITableViewCell {
    
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblRol: UILabel!
    @IBOutlet weak var lblEmail: UILabel!
    @IBOutlet weak var lblDni: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var viewEstado: UIView! 
    
    override func awakeFromNib() {
        super.awakeFromNib()
        viewEstado.layer.cornerRadius = viewEstado.frame.width / 2
    }
    
    func configurar(con usuario: Usuario) {
        lblNombre.text = "\(usuario.nombres) \(usuario.apellidos)"
        lblEmail.text = usuario.email
        lblDni.text = "DNI: \(usuario.dni)"
        lblRol.text = "\(usuario.rol)"
        
        if usuario.activo {
            lblEstado.text = "ACTIVO"
            lblEstado.textColor = .systemGreen
            viewEstado.backgroundColor = .systemGreen
        } else {
            lblEstado.text = "BLOQUEADO"
            lblEstado.textColor = .systemRed
            viewEstado.backgroundColor = .systemRed
        }
    }
}
