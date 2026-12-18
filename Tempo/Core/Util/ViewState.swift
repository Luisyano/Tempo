
import Foundation

enum ViewState<Value: Equatable>: Equatable {
    case cargando
    case cargada(Value)
    case vacia(titulo: String, mensaje: String, accionTitulo: String? = nil)
    case error(String)
}
