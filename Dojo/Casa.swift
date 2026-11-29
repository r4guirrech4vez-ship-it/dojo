import SwiftUI
import SwiftData
import VisionKit

// MARK: - Modelos

@Model
final class Producto {
    var nombre: String
    var codigo: String = ""
    var categoria: String = "Despensa"
    var cantidad: Double = 0
    var minimo: Double = 1
    var cantidadMensual: Double = 0
    var unidad: String = "un"
    var precio: Int = 0
    @Attribute(.externalStorage) var foto: Data?
    var createdAt: Date = Date()
    var actualizado: Date = Date()

    init(nombre: String, codigo: String = "", categoria: String = "Despensa", cantidad: Double = 1, minimo: Double = 1, unidad: String = "un") {
        self.nombre = nombre
        self.codigo = codigo
        self.categoria = categoria
        self.cantidad = cantidad
        self.minimo = minimo
        self.unidad = unidad
        self.createdAt = Date()
        self.actualizado = Date()
    }

    var bajoMinimo: Bool { cantidad <= minimo }
}

@Model
final class ItemCompra {
    var nombre: String
    var cantidad: Double = 1
    var unidad: String = "un"
    var categoria: String = "Despensa"
    var precio: Int = 0
    var comprado: Bool = false
    var codigoProducto: String = ""
    var createdAt: Date = Date()
    var compradoEn: Date?

    init(nombre: String, cantidad: Double = 1, unidad: String = "un", categoria: String = "Despensa", codigoProducto: String = "", precio: Int = 0) {
        self.nombre = nombre
        self.cantidad = cantidad
        self.unidad = unidad
        self.categoria = categoria
        self.codigoProducto = codigoProducto
        self.precio = precio
        self.createdAt = Date()
    }
}

enum Casa {
    static let categorias = ["Despensa", "Refrigerador", "Congelador", "Frutas y verduras", "Carnes", "Lácteos", "Panadería",
                             "Bebidas", "Aseo", "Baño", "Mascotas", "Bebé", "Farmacia", "Ferretería", "Otros"]
    static let unidades = ["un", "kg", "g", "L", "ml", "paquete", "caja"]

    static func texto(_ n: Double) -> String {
        n == n.rounded() ? String(Int(n)) : String(format: "%.1f", n).replacingOccurrences(of: ".", with: ",")
    }

    /// Si el producto quedó en o bajo el mínimo y no está pendiente en la lista, lo agrega.
    @MainActor
    static func revisarMinimo(_ p: Producto, en context: ModelContext) {
        guard p.bajoMinimo else { return }
        let pendientes = (try? context.fetch(FetchDescriptor<ItemCompra>())) ?? []
        let clave = Sugerencias.normalizar(p.nombre)
        let ya = pendientes.contains { !$0.comprado && Sugerencias.normalizar($0.nombre) == clave }
        guard !ya else { return }
        let falta = max(1, (p.cantidadMensual > 0 ? p.cantidadMensual : p.minimo * 2) - p.cantidad)
        context.insert(ItemCompra(nombre: p.nombre, cantidad: falta.rounded(.up), unidad: p.unidad,
                                  categoria: p.categoria, codigoProducto: p.codigo, precio: p.precio))
        try? context.save()
    }

    /// Busca el nombre de un producto por código de barras en Open Food Facts (gratis, sin cuenta).
    static func buscarEnInternet(codigo: String) async -> String? {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(codigo).json?fields=product_name,product_name_es,brands") else { return nil }
        var pedido = URLRequest(url: url)
        pedido.timeoutInterval = 8
        pedido.setValue("Dojo-iOS/1.0", forHTTPHeaderField: "User-Agent")
        guard let respuesta = try? await URLSession.shared.data(for: pedido),
              let json = try? JSONSerialization.jsonObject(with: respuesta.0) as? [String: Any],
              let producto = json["product"] as? [String: Any] else { return nil }
        let nombre = (producto["product_name_es"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (producto["product_name"] as? String) ?? ""
        let marca = (producto["brands"] as? String)?.split(separator: ",").first.map(String.init) ?? ""
        let completo = [nombre, marca].filter { !$0.isEmpty }.joined(separator: " · ")
        return completo.isEmpty ? nil : completo
    }
}

// MARK: - Escáner de código de barras

struct EscanerCodigo: UIViewControllerRepresentable {
    var alLeer: (String) -> Void

    static var disponible: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func makeCoordinator() -> Coordinador { Coordinador(alLeer: alLeer) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {
        if !vc.isScanning {
            try? vc.startScanning()
        }
    }

    static func dismantleUIViewController(_ vc: DataScannerViewController, coordinator: Coordinador) {
        vc.stopScanning()
    }

    final class Coordinador: NSObject, DataScannerViewControllerDelegate {
        let alLeer: (String) -> Void
        private var leido = false

        init(alLeer: @escaping (String) -> Void) { self.alLeer = alLeer }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !leido else { return }
            for item in addedItems {
                if case .barcode(let codigo) = item, let texto = codigo.payloadStringValue, !texto.isEmpty {
                    leido = true
                    alLeer(texto)
                    return
                }
            }
        }
    }
}

struct HojaEscaner: View {
    var alLeer: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if EscanerCodigo.disponible {
                    EscanerCodigo { codigo in
                        alLeer(codigo)
                        dismiss()
                    }
                    .ignoresSafeArea()
                } else {
                    Text("El escáner necesita permiso de cámara. Revísalo en Ajustes > Dojo.")
                        .foregroundStyle(Tema.tenue)
                        .padding()
                }
            }
            .navigationTitle("Escanear código")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Pantalla Casa

struct CasaView: View {
    enum Seccion: String, CaseIterable { case compras = "Compras", inventario = "Inventario", finanzas = "Finanzas" }
    @State private var seccion: Seccion = .compras

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sección", selection: $seccion) {
                    ForEach(Seccion.allCases, id: \.self) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                switch seccion {
                case .compras: ComprasView()
                case .inventario: InventarioView()
                case .finanzas: FinanzasView()
                }
            }
            .background(FondoAnimado())
            .navigationTitle("Casa")
        }
    }
}

// MARK: - Lista de compras

struct ComprasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ItemCompra.createdAt) private var items: [ItemCompra]
    @Query(sort: \Producto.nombre) private var productos: [Producto]

    @State private var nuevo = ""
    @State private var registrarGasto = false

    private var pendientes: [ItemCompra] { items.filter { !$0.comprado } }
    private var comprados: [ItemCompra] {
        items.filter { $0.comprado && ($0.compradoEn.map { Calendar.current.isDate($0, equalTo: Date(), toGranularity: .month) } ?? false) }
    }
    private var totalEstimado: Int { pendientes.reduce(0) { $0 + Int(Double($1.precio) * $1.cantidad) } }
    private var totalComprado: Int { comprados.reduce(0) { $0 + Int(Double($1.precio) * $1.cantidad) } }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("Agregar a la lista", text: $nuevo)
                        .onSubmit(agregar)
                    Button(action: agregar) {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                    .disabled(nuevo.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Button {
                    armarMes()
                } label: {
                    Label("Armar la lista del mes", systemImage: "cart.badge.plus")
                }
            } footer: {
                Text("Lo que se acaba en el inventario entra solo a la lista. \"Armar la lista del mes\" agrega todo lo que marcaste con cantidad mensual.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                if pendientes.isEmpty {
                    Text("La lista está vacía.").foregroundStyle(Tema.tenue)
                }
                ForEach(pendientes) { item in
                    FilaCompra(item: item) { marcarComprado(item) }
                }
                .onDelete { idx in
                    for i in idx { context.delete(pendientes[i]) }
                    try? context.save()
                }
            } header: {
                HStack {
                    Text("Por comprar (\(pendientes.count))")
                    Spacer()
                    if totalEstimado > 0 { Text("≈ $\(Formato.numero(totalEstimado))") }
                }
            }
            .listRowBackground(Tema.tarjeta)

            if !comprados.isEmpty {
                Section {
                    ForEach(comprados.reversed()) { item in
                        FilaCompra(item: item) {
                            item.comprado = false
                            item.compradoEn = nil
                            try? context.save()
                        }
                    }
                    Button {
                        registrarGasto = true
                    } label: {
                        Label("Registrar el gasto del supermercado", systemImage: "banknote")
                    }
                } header: {
                    HStack {
                        Text("Comprado este mes")
                        Spacer()
                        if totalComprado > 0 { Text("$\(Formato.numero(totalComprado))") }
                    }
                }
                .listRowBackground(Tema.tarjeta)
            }
        }
        .scrollContentBackground(.hidden)
        .sheet(isPresented: $registrarGasto) {
            NuevoMovimientoView(tipoInicial: .gasto, montoInicial: totalComprado, categoriaInicial: "Supermercado")
        }
    }

    private func agregar() {
        let limpio = nuevo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        let p = productos.first { Sugerencias.normalizar($0.nombre) == Sugerencias.normalizar(limpio) }
        context.insert(ItemCompra(nombre: p?.nombre ?? limpio, cantidad: 1, unidad: p?.unidad ?? "un",
                                  categoria: p?.categoria ?? "Despensa", codigoProducto: p?.codigo ?? "", precio: p?.precio ?? 0))
        try? context.save()
        nuevo = ""
    }

    private func armarMes() {
        let pendientesNombres = Set(pendientes.map { Sugerencias.normalizar($0.nombre) })
        for p in productos where p.cantidadMensual > 0 && !pendientesNombres.contains(Sugerencias.normalizar(p.nombre)) {
            let falta = max(0, p.cantidadMensual - p.cantidad)
            if falta > 0 {
                context.insert(ItemCompra(nombre: p.nombre, cantidad: falta.rounded(.up), unidad: p.unidad,
                                          categoria: p.categoria, codigoProducto: p.codigo, precio: p.precio))
            }
        }
        try? context.save()
    }

    /// Al comprar, suma al inventario el producto correspondiente.
    private func marcarComprado(_ item: ItemCompra) {
        item.comprado = true
        item.compradoEn = Date()
        let clave = Sugerencias.normalizar(item.nombre)
        if let p = productos.first(where: { (!item.codigoProducto.isEmpty && $0.codigo == item.codigoProducto) || Sugerencias.normalizar($0.nombre) == clave }) {
            p.cantidad += item.cantidad
            p.actualizado = Date()
            if item.precio > 0 { p.precio = item.precio }
        }
        try? context.save()
    }
}

struct FilaCompra: View {
    @Bindable var item: ItemCompra
    let alMarcar: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: alMarcar) {
                Image(systemName: item.comprado ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.comprado ? Color.green : Tema.dorado)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.nombre).strikethrough(item.comprado)
                Text("\(item.categoria)\(item.precio > 0 ? " · $\(Formato.numero(item.precio)) c/u" : "")")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
            }
            Spacer()
            if !item.comprado {
                Stepper("", value: $item.cantidad, in: 1...99, step: 1)
                    .labelsHidden()
                    .scaleEffect(0.8)
            }
            Text("\(Casa.texto(item.cantidad)) \(item.unidad)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Tema.tenue)
                .frame(minWidth: 44, alignment: .trailing)
        }
    }
}

// MARK: - Inventario

struct InventarioView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Producto.nombre) private var productos: [Producto]
    @State private var busqueda = ""
    @State private var nuevo = false
    @State private var escaneando = false
    @State private var codigoLeido: String?
    @State private var editando: Producto?

    private var filtrados: [Producto] {
        busqueda.isEmpty ? productos : productos.filter { Sugerencias.coincide(busqueda, con: $0.nombre + " " + $0.categoria) }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    Button {
                        escaneando = true
                    } label: {
                        Label("Escanear", systemImage: "barcode.viewfinder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Tema.dorado)
                    .foregroundStyle(.black)
                    Button {
                        codigoLeido = nil
                        nuevo = true
                    } label: {
                        Label("Agregar a mano", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                TextField("Buscar en la casa", text: $busqueda)
            } footer: {
                Text("Escanea el código de barras: si ya lo tienes suma uno; si es nuevo, lo busca en internet y lo crea. Cuando algo llega al mínimo, pasa a la lista de compras.")
            }
            .listRowBackground(Tema.tarjeta)

            let bajos = filtrados.filter(\.bajoMinimo)
            if !bajos.isEmpty {
                Section("Por acabarse") {
                    ForEach(bajos) { p in fila(p) }
                }
                .listRowBackground(Tema.tarjeta)
            }

            ForEach(Casa.categorias, id: \.self) { cat in
                let lista = filtrados.filter { $0.categoria == cat && !$0.bajoMinimo }
                if !lista.isEmpty {
                    Section(cat) {
                        ForEach(lista) { p in fila(p) }
                    }
                    .listRowBackground(Tema.tarjeta)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .sheet(isPresented: $escaneando) {
            HojaEscaner { codigo in leer(codigo) }
        }
        .sheet(isPresented: $nuevo) {
            EditarProductoView(producto: nil, codigo: codigoLeido ?? "")
        }
        .sheet(item: $editando) { p in
            EditarProductoView(producto: p, codigo: p.codigo)
        }
    }

    private func fila(_ p: Producto) -> some View {
        HStack(spacing: 12) {
            if let datos = p.foto, let img = UIImage(data: datos) {
                Image(uiImage: img).resizable().scaledToFill().frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                Image(systemName: "shippingbox.fill").foregroundStyle(Tema.dorado).frame(width: 40, height: 40)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(p.nombre).lineLimit(1)
                Text("Mínimo \(Casa.texto(p.minimo)) \(p.unidad)\(p.precio > 0 ? " · $\(Formato.numero(p.precio))" : "")")
                    .font(.caption)
                    .foregroundStyle(p.bajoMinimo ? Color.orange : Tema.tenue)
            }
            Spacer()
            Button {
                p.cantidad = max(0, p.cantidad - 1)
                p.actualizado = Date()
                try? context.save()
                Casa.revisarMinimo(p, en: context)
            } label: {
                Image(systemName: "minus.circle").font(.title3)
            }
            .buttonStyle(.plain)
            Text(Casa.texto(p.cantidad))
                .font(.headline.monospacedDigit())
                .frame(minWidth: 30)
                .foregroundStyle(p.bajoMinimo ? Color.orange : Color.white)
            Button {
                p.cantidad += 1
                p.actualizado = Date()
                try? context.save()
            } label: {
                Image(systemName: "plus.circle").font(.title3)
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .onTapGesture { editando = p }
        .swipeActions {
            Button(role: .destructive) {
                context.delete(p)
                try? context.save()
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }

    private func leer(_ codigo: String) {
        if let p = productos.first(where: { $0.codigo == codigo }) {
            p.cantidad += 1
            p.actualizado = Date()
            try? context.save()
            editando = p
        } else {
            codigoLeido = codigo
            // Espera a que se cierre el escáner antes de abrir la ficha nueva.
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 600_000_000)
                nuevo = true
            }
        }
    }
}

struct EditarProductoView: View {
    let producto: Producto?
    let codigo: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var nombre = ""
    @State private var categoria = "Despensa"
    @State private var cantidad: Double = 1
    @State private var minimo: Double = 1
    @State private var mensual: Double = 0
    @State private var unidad = "un"
    @State private var precio = 0
    @State private var foto: UIImage?
    @State private var camara = false
    @State private var buscando = false
    @State private var cargado = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre del producto", text: $nombre)
                    if buscando {
                        HStack { ProgressView(); Text("Buscando el producto por su código…").font(.caption) }
                    }
                    if !codigo.isEmpty {
                        LabeledContent("Código", value: codigo)
                    }
                    Picker("Categoría", selection: $categoria) {
                        ForEach(Casa.categorias, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Unidad", selection: $unidad) {
                        ForEach(Casa.unidades, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    Stepper("Tengo: \(Casa.texto(cantidad)) \(unidad)", value: $cantidad, in: 0...999, step: 1)
                    Stepper("Avisar con: \(Casa.texto(minimo)) \(unidad)", value: $minimo, in: 0...99, step: 1)
                    Stepper("Compra mensual: \(Casa.texto(mensual)) \(unidad)", value: $mensual, in: 0...99, step: 1)
                    HStack {
                        Text("Precio")
                        Spacer()
                        TextField("$0", value: $precio, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                } footer: {
                    Text("Cuando quede en la cantidad de aviso, pasa sola a la lista de compras. La compra mensual se usa para armar la lista del mes.")
                }
                Section {
                    if let foto {
                        Image(uiImage: foto).resizable().scaledToFit().frame(maxHeight: 180)
                    }
                    Button(foto == nil ? "Tomar foto" : "Cambiar foto") { camara = true }
                }
            }
            .navigationTitle(producto == nil ? "Nuevo producto" : "Producto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: guardar)
                        .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .fullScreenCover(isPresented: $camara) {
                CamaraView(alTomar: { foto = $0 }, alCerrar: { camara = false }).ignoresSafeArea()
            }
            .onAppear(perform: cargar)
        }
    }

    private func cargar() {
        guard !cargado else { return }
        cargado = true
        if let p = producto {
            nombre = p.nombre
            categoria = p.categoria
            cantidad = p.cantidad
            minimo = p.minimo
            mensual = p.cantidadMensual
            unidad = p.unidad
            precio = p.precio
            foto = p.foto.flatMap { UIImage(data: $0) }
        } else if !codigo.isEmpty {
            buscando = true
            let c = codigo
            Task { @MainActor in
                if let encontrado = await Casa.buscarEnInternet(codigo: c), nombre.isEmpty {
                    nombre = encontrado
                }
                buscando = false
            }
        }
    }

    private func guardar() {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        let p = producto ?? Producto(nombre: limpio, codigo: codigo)
        if producto == nil { context.insert(p) }
        p.nombre = limpio
        p.categoria = categoria
        p.cantidad = cantidad
        p.minimo = minimo
        p.cantidadMensual = mensual
        p.unidad = unidad
        p.precio = precio
        if let foto { p.foto = foto.evidenciaJPEG(lado: 600) }
        p.actualizado = Date()
        try? context.save()
        Casa.revisarMinimo(p, en: context)
        dismiss()
    }
}
