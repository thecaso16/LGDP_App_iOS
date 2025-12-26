//
//  ReporteTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 13/12/25.
//

import UIKit

class ReporteTableViewCell: UITableViewCell {
    
    @IBOutlet weak var numPedidoLabel: UILabel!
    @IBOutlet weak var clienteLabel: UILabel!
    @IBOutlet weak var estadoLabel: UILabel!
    @IBOutlet weak var totalPedidoLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        // Configure the view for the selected state
    }
    
}
