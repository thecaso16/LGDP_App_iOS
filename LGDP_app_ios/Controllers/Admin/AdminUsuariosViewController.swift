//
//  AdminUsuariosViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 24/12/25.
//


import UIKit

class AdminUsuariosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var tablaUsuarios: UITableView!
    var usuarios: [Usuario] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tablaUsuarios.dataSource = self
        tablaUsuarios.delegate = self
        
        setupNavigationBar()
        cargarDatos()
    }
    
    private func setupNavigationBar() {
        self.title = "Gestión de Trabajadores"
        let addBtn = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(btnNuevoUsuario))
        self.navigationItem.rightBarButtonItem = addBtn
    }
    
    @objc func cargarDatos() {
        // Asumiendo que agregaste 'obtenerUsuarios' a tu AdminService
        AdminService.shared.obtenerUsuarios { [weak self] lista in
            self?.usuarios = lista
            DispatchQueue.main.async {
                self?.tablaUsuarios.reloadData()
            }
        }
    }
    
    private func navegarADetalle(con usuario: Usuario? = nil) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let detalleVC = storyboard.instantiateViewController(withIdentifier: "DetalleUsuarioViewController") as? RegisterViewController {
            detalleVC.usuarioAEditar = usuario
            navigationController?.pushViewController(detalleVC, animated: true)
        }
    }
    
    @objc func btnNuevoUsuario() { navegarADetalle() }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return usuarios.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "usuariosList", for: indexPath) as! UsuariosTableViewCell
        cell.configurar(con: usuarios[indexPath.row])
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        navegarADetalle(con: usuarios[indexPath.row])
    }
}
