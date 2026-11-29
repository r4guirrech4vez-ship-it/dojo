import SwiftUI
import SwiftData
import Charts

enum TipoMovimiento: String, CaseIterable, Identifiable {
    case gasto, ingreso
    var id: String { rawValue }
    var nombre: String { self == .gasto ? "Gasto" : "Ingreso" }
}

@Model
final class Movimiento {
    var tipoRaw: String
    var monto: Int
    var categoria: String
    var descripcion: String = ""
    var fecha: Date
    var medio: String = "Débito"
    @Attribute(.externalStorage) var boleta: Data?
    var anulado: Bool = false
    var motivoAnulacion: String = ""
    var createdAt: Date = Date()

    init(tipo: TipoMovimiento, monto: Int, categoria: String, descripcion: String = "", fecha: Date = Date(), medio: String = "Débito") {
        self.tipoRaw = tipo.rawValue
        self.monto = monto
        self.categoria = categoria
        self.descripcion = descripcion
        self.fecha = fecha
        self.medio = medio
        self.createdAt = Date()
    }

    var tipo: TipoMovimiento { TipoMovimiento(rawValue: tipoRaw) ?? .gasto }
}

enum Finanzas {
    static let categoriasGasto = ["Supermercado", "Comida fuera", "Transporte", "Bencina", "Cuentas básicas", "Arriendo o dividendo",
                                  "Colegio", "Salud", "Deporte", "Ropa", "Hogar", "Mascotas", "Entretención", "Regalos",
                                  "Tarjeta de crédito", "Créditos", "Vicios", "Otros"]
    static let categoriasIngreso = ["Sueldo", "Honorarios", "Bono", "Venta", "Devolución", "Intereses", "Otros"]
    static let medios = ["Débito", "Crédito", "Efectivo", "Transferencia"]

    static func pesos(_ n: Int) -> String { "$\(Formato.numero(n))" }
}

// MARK: - Resumen de finanzas

struct FinanzasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Movimiento.fecha, order: .reverse) private var todos: [Movimiento]
    @State private var mes = Date()
    @State private var nuevo: TipoMovimiento?
    @State private var aAnular: Movimiento?
    @State private var motivo = ""

    private var delMes: [Movimiento] {
        todos.filter { !$0.anulado && Calendar.current.isDate($0.fecha, equalTo: mes, toGranularity: .month) }
    }
    private var ingresos: Int { delMes.filter { $0.tipo == .ingreso }.reduce(0) { $0 + $1.monto } }
    private var gastos: Int { delMes.filter { $0.tipo == .gasto }.reduce(0) { $0 + $1.monto } }
    private var porCategoria: [(String, Int)] {
        Dictionary(grouping: delMes.filter { $0.tipo == .gasto }, by: \.categoria)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.monto }) }
            .sorted { $0.1 > $1.1 }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Button { cambiarMes(-1) } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(mes.formatted(.dateTime.month(.wide).year()).capitalized).font(.headline)
                    Spacer()
                    Button { cambiarMes(1) } label: { Image(systemName: "chevron.right") }
                }
                .buttonStyle(.borderless)
                HStack(spacing: 10) {
                    Dato(valor: Finanzas.pesos(ingresos), titulo: "Ingresos", icono: "arrow.down.circle.fill", color: .green)
                    Dato(valor: Finanzas.pesos(gastos), titulo: "Gastos", icono: "arrow.up.circle.fill", color: .red)
                    Dato(valor: Finanzas.pesos(ingresos - gastos), titulo: "Saldo", icono: "equal.circle.fill",
                         color: ingresos >= gastos ? Tema.dorado : .orange)
                }
                HStack(spacing: 10) {
                    Button { nuevo = .gasto } label: {
                        Label("Gasto", systemImage: "minus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(.red)
                    Button { nuevo = .ingreso } label: {
                        Label("Ingreso", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(.green)
                }
            } footer: {
                Text("Cada movimiento con foto de la boleta suma 5 XP comprobada en Finanzas; sin foto, 1 XP. Para la contabilidad completa sigue usando Bóveda.")
            }
            .listRowBackground(Tema.tarjeta)

            if !porCategoria.isEmpty {
                Section("Gastos por categoría") {
                    Chart(porCategoria, id: \.0) { item in
                        BarMark(x: .value("Monto", item.1), y: .value("Categoría", item.0))
                            .foregroundStyle(Tema.dorado.gradient)
                            .annotation(position: .trailing) {
                                Text(Finanzas.pesos(item.1)).font(.caption2).foregroundStyle(Tema.tenue)
                            }
                    }
                    .chartXAxis(.hidden)
                    .frame(height: CGFloat(max(1, porCategoria.count)) * 30 + 10)
                }
                .listRowBackground(Tema.tarjeta)
            }

            Section("Movimientos") {
                if delMes.isEmpty {
                    Text("Sin movimientos este mes.").foregroundStyle(Tema.tenue)
                }
                ForEach(todos.filter { Calendar.current.isDate($0.fecha, equalTo: mes, toGranularity: .month) }) { m in
                    FilaMovimiento(movimiento: m)
                        .swipeActions {
                            if !m.anulado {
                                Button {
                                    motivo = ""
                                    aAnular = m
                                } label: { Label("Anular", systemImage: "arrow.uturn.backward") }
                                .tint(.red)
                            }
                        }
                }
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .sheet(item: $nuevo) { t in
            NuevoMovimientoView(tipoInicial: t)
        }
        .alert("Anular movimiento", isPresented: Binding(get: { aAnular != nil }, set: { if !$0 { aAnular = nil } })) {
            TextField("Motivo", text: $motivo)
            Button("Anular", role: .destructive) {
                if let m = aAnular {
                    m.anulado = true
                    m.motivoAnulacion = motivo
                    try? context.save()
                }
                aAnular = nil
            }
            Button("Cancelar", role: .cancel) { aAnular = nil }
        } message: {
            Text("Queda tachado en la lista; no se borra.")
        }
    }

    private func cambiarMes(_ n: Int) {
        mes = Calendar.current.date(byAdding: .month, value: n, to: mes) ?? mes
    }
}

struct FilaMovimiento: View {
    let movimiento: Movimiento
    @State private var verBoleta = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: movimiento.tipo == .gasto ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .foregroundStyle(movimiento.tipo == .gasto ? Color.red : Color.green)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(movimiento.descripcion.isEmpty ? movimiento.categoria : movimiento.descripcion)
                    .strikethrough(movimiento.anulado, color: .red)
                Text("\(movimiento.categoria) · \(movimiento.medio) · \(movimiento.fecha.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(Tema.tenue)
                if movimiento.anulado {
                    Text("Anulado: \(movimiento.motivoAnulacion)").font(.caption2).foregroundStyle(.red)
                }
            }
            Spacer()
            if movimiento.boleta != nil {
                Button { verBoleta = true } label: {
                    Image(systemName: "doc.text.image.fill").foregroundStyle(.green)
                }
                .buttonStyle(.plain)
            }
            Text("\(movimiento.tipo == .gasto ? "−" : "+")\(Finanzas.pesos(movimiento.monto))")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(movimiento.anulado ? Tema.tenue : (movimiento.tipo == .gasto ? Color.white : Color.green))
        }
        .sheet(isPresented: $verBoleta) {
            if let datos = movimiento.boleta, let img = UIImage(data: datos) {
                ScrollView {
                    Image(uiImage: img).resizable().scaledToFit().padding()
                }
                .presentationDragIndicator(.visible)
            }
        }
    }
}

struct NuevoMovimientoView: View {
    var tipoInicial: TipoMovimiento = .gasto
    var montoInicial: Int = 0
    var categoriaInicial: String = ""

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var tipo: TipoMovimiento = .gasto
    @State private var monto = 0
    @State private var categoria = ""
    @State private var descripcion = ""
    @State private var fecha = Date()
    @State private var medio = "Débito"
    @State private var boleta: UIImage?
    @State private var camara = false
    @State private var cargado = false

    private var categorias: [String] { tipo == .gasto ? Finanzas.categoriasGasto : Finanzas.categoriasIngreso }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $tipo) {
                        ForEach(TipoMovimiento.allCases) { Text($0.nombre).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text("$").font(.title2.weight(.bold))
                        TextField("0", value: $monto, format: .number)
                            .keyboardType(.numberPad)
                            .font(.title2.weight(.bold))
                    }
                    Picker("Categoría", selection: $categoria) {
                        ForEach(categorias, id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Detalle (opcional)", text: $descripcion)
                    DatePicker("Fecha", selection: $fecha, in: ...Date(), displayedComponents: .date)
                    Picker("Medio de pago", selection: $medio) {
                        ForEach(Finanzas.medios, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    if let boleta {
                        Image(uiImage: boleta).resizable().scaledToFit().frame(maxHeight: 220)
                    }
                    Button(boleta == nil ? "Tomar foto de la boleta" : "Repetir foto") { camara = true }
                } footer: {
                    Text("Con foto suma 5 XP comprobada; sin foto, 1 XP.")
                }
            }
            .navigationTitle("Nuevo movimiento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: guardar).disabled(monto <= 0)
                }
            }
            .fullScreenCover(isPresented: $camara) {
                CamaraView(alTomar: { boleta = $0 }, alCerrar: { camara = false }).ignoresSafeArea()
            }
            .onAppear {
                guard !cargado else { return }
                cargado = true
                tipo = tipoInicial
                monto = montoInicial
                categoria = categoriaInicial.isEmpty ? (tipoInicial == .gasto ? Finanzas.categoriasGasto[0] : Finanzas.categoriasIngreso[0]) : categoriaInicial
            }
            .onChange(of: tipo) { _, t in
                if !categorias.contains(categoria) {
                    categoria = t == .gasto ? Finanzas.categoriasGasto[0] : Finanzas.categoriasIngreso[0]
                }
            }
        }
    }

    private func guardar() {
        let m = Movimiento(tipo: tipo, monto: monto, categoria: categoria,
                           descripcion: descripcion.trimmingCharacters(in: .whitespacesAndNewlines), fecha: fecha, medio: medio)
        m.boleta = boleta?.evidenciaJPEG(lado: 1400)
        context.insert(m)
        let conFoto = m.boleta != nil
        context.insert(XPEvent(amount: conFoto ? 5 : 1, area: .finanzas,
                               reason: "\(tipo.nombre) registrado: \(categoria)\(conFoto ? " (con boleta)" : "")",
                               evidencia: conFoto ? .comprobada : .sin))
        try? context.save()
        dismiss()
    }
}
