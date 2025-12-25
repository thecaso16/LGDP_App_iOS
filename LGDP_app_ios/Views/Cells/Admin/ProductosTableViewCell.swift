//
//  ProductosTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//

import UIKit

class ProductosTableViewCell: UITableViewCell {
    
    @IBOutlet weak var imgProducto: UIImageView!
    @IBOutlet weak var lblIdProd: UILabel!
    @IBOutlet weak var lblDescripcion: UILabel!
    @IBOutlet weak var lblPrecio: UILabel!
    @IBOutlet weak var lblStock: UILabel!
    @IBOutlet weak var lblNombre: UILabel!
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        imgProducto.layer.cornerRadius = 8
        imgProducto.clipsToBounds = true
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        // Configure the view for the selected state
    }
    
}
