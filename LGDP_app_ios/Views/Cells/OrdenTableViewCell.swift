//
//  OrdenTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 13/12/25.
//

import UIKit

class OrdenTableViewCell: UITableViewCell {
    
    @IBOutlet weak var lblNum: UILabel!
    @IBOutlet weak var lblHora: UILabel!
    @IBOutlet weak var lblCliente: UILabel!
    @IBOutlet weak var lblTotal: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    
    
    // Callback para avisar al ViewController
    private var pedidoID: String?
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
    }
    
}
