import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - Formato del respaldo (JSON)

struct RespaldoDojo: Codable {
    var version = 1
    var creado = Date()
    var inicio: Double
    var rango: Int
    var cierreHasta: Double
    var tareas: [TareaR]
    var tiempos: [TiempoR]
    var vicios: [VicioR]
    var eventos: [EventoR]
    var lugares: [LugarR]

    struct TareaR: Codable {
        var title: String, areaRaw: String, dificultadRaw: Int, dueDate: Date?, remind: Bool
        var isDone: Bool, completedAt: Date?, createdAt: Date, notificationID: String
        var foto: Data?, latitud: Double?, longitud: Double?, lugar: String, xpOtorgada: Int
        var anulada: Bool, motivoAnulacion: String
    }
    struct TiempoR: Codable {
        var categoriaRaw: String, date: Date, minutes: Int, note: String, verified: Bool
        var latInicio: Double?, lonInicio: Double?, latFin: Double?, lonFin: Double?
        var lugarInicio: String, lugarFin: String, xpOtorgada: Int, anulada: Bool, motivoAnulacion: String
    }
    struct VicioR: Codable {
        var name: String, since: Date, relapses: Int, lastAwarded: Date, createdAt: Date, archivado: Bool
    }
    struct EventoR: Codable {
        var date: Date, amount: Int, areaRaw: String, reason: String, evidenciaRaw: Int, esCorreccion: Bool, creadoEn: Date
    }
    struct LugarR: Codable {
        var nombre: String, latitud: Double, longitud: Double, radio: Double, createdAt: Date
    }
}

enum Respaldo {
    private static let claveCarpeta = "respaldoCarpeta"
    private static let claveUltimo = "respaldoUltimo"
    static let nombreArchivo = "Dojo-respaldo.json"

    // MARK: Crear

    @MainActor
    static func generar(_ context: ModelContext) throws -> Data {
        func todos<T: PersistentModel>(_ tipo: T.Type) -> [T] {
            (try? context.fetch(FetchDescriptor<T>())) ?? []
        }
        let d = UserDefaults.standard
        let r = RespaldoDojo(
            inicio: d.double(forKey: "inicio"),
            rango: d.integer(forKey: "rango"),
            cierreHasta: d.double(forKey: "cierreHasta"),
            tareas: todos(TaskItem.self).map {
                .init(title: $0.title, areaRaw: $0.areaRaw, dificultadRaw: $0.dificultadRaw, dueDate: $0.dueDate,
                      remind: $0.remind, isDone: $0.isDone, completedAt: $0.completedAt, createdAt: $0.createdAt,
                      notificationID: $0.notificationID, foto: $0.foto, latitud: $0.latitud, longitud: $0.longitud,
                      lugar: $0.lugar, xpOtorgada: $0.xpOtorgada, anulada: $0.anulada, motivoAnulacion: $0.motivoAnulacion)
            },
            tiempos: todos(TimeEntry.self).map {
                .init(categoriaRaw: $0.categoriaRaw, date: $0.date, minutes: $0.minutes, note: $0.note, verified: $0.verified,
                      latInicio: $0.latInicio, lonInicio: $0.lonInicio, latFin: $0.latFin, lonFin: $0.lonFin,
                      lugarInicio: $0.lugarInicio, lugarFin: $0.lugarFin, xpOtorgada: $0.xpOtorgada,
                      anulada: $0.anulada, motivoAnulacion: $0.motivoAnulacion)
            },
            vicios: todos(Vice.self).map {
                .init(name: $0.name, since: $0.since, relapses: $0.relapses, lastAwarded: $0.lastAwarded,
                      createdAt: $0.createdAt, archivado: $0.archivado)
            },
            eventos: todos(XPEvent.self).map {
                .init(date: $0.date, amount: $0.amount, areaRaw: $0.areaRaw, reason: $0.reason,
                      evidenciaRaw: $0.evidenciaRaw, esCorreccion: $0.esCorreccion, creadoEn: $0.creadoEn)
            },
            lugares: todos(Lugar.self).map {
                .init(nombre: $0.nombre, latitud: $0.latitud, longitud: $0.longitud, radio: $0.radio, createdAt: $0.createdAt)
            }
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(r)
    }

    // MARK: Restaurar (reemplaza todo lo que hay en el teléfono)

    @MainActor
    static func restaurar(_ datos: Data, en context: ModelContext) throws -> RespaldoDojo {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let r = try decoder.decode(RespaldoDojo.self, from: datos)

        try context.delete(model: TaskItem.self)
        try context.delete(model: TimeEntry.self)
        try context.delete(model: Vice.self)
        try context.delete(model: XPEvent.self)
        try context.delete(model: Lugar.self)

        for t in r.tareas {
            let x = TaskItem(title: t.title)
            x.areaRaw = t.areaRaw
            x.dificultadRaw = t.dificultadRaw
            x.dueDate = t.dueDate
            x.remind = t.remind
            x.isDone = t.isDone
            x.completedAt = t.completedAt
            x.createdAt = t.createdAt
            x.notificationID = t.notificationID
            x.foto = t.foto
            x.latitud = t.latitud
            x.longitud = t.longitud
            x.lugar = t.lugar
            x.xpOtorgada = t.xpOtorgada
            x.anulada = t.anulada
            x.motivoAnulacion = t.motivoAnulacion
            context.insert(x)
        }
        for t in r.tiempos {
            let x = TimeEntry(categoria: CategoriaTiempo(rawValue: t.categoriaRaw) ?? .ocio, date: t.date,
                              minutes: t.minutes, note: t.note, verified: t.verified)
            x.categoriaRaw = t.categoriaRaw
            x.latInicio = t.latInicio
            x.lonInicio = t.lonInicio
            x.latFin = t.latFin
            x.lonFin = t.lonFin
            x.lugarInicio = t.lugarInicio
            x.lugarFin = t.lugarFin
            x.xpOtorgada = t.xpOtorgada
            x.anulada = t.anulada
            x.motivoAnulacion = t.motivoAnulacion
            context.insert(x)
        }
        for v in r.vicios {
            let x = Vice(name: v.name)
            x.since = v.since
            x.relapses = v.relapses
            x.lastAwarded = v.lastAwarded
            x.createdAt = v.createdAt
            x.archivado = v.archivado
            context.insert(x)
        }
        for e in r.eventos {
            let x = XPEvent(amount: e.amount, area: Area(rawValue: e.areaRaw) ?? .disciplina, reason: e.reason,
                            date: e.date, evidencia: Evidencia(rawValue: e.evidenciaRaw) ?? .sin,
                            esCorreccion: e.esCorreccion)
            x.areaRaw = e.areaRaw
            x.creadoEn = e.creadoEn
            context.insert(x)
        }
        for l in r.lugares {
            let x = Lugar(nombre: l.nombre, latitud: l.latitud, longitud: l.longitud, radio: l.radio)
            x.createdAt = l.createdAt
            context.insert(x)
        }
        try context.save()

        let d = UserDefaults.standard
        if r.inicio > 0 { d.set(r.inicio, forKey: "inicio") }
        d.set(r.rango, forKey: "rango")
        if r.cierreHasta > 0 { d.set(r.cierreHasta, forKey: "cierreHasta") }
        return r
    }

    // MARK: Respaldo automático diario

    static var ultimo: Date? {
        let t = UserDefaults.standard.double(forKey: claveUltimo)
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    static var carpetaElegida: URL? {
        guard let datos = UserDefaults.standard.data(forKey: claveCarpeta) else { return nil }
        var vieja = false
        return try? URL(resolvingBookmarkData: datos, options: [], relativeTo: nil, bookmarkDataIsStale: &vieja)
    }

    static func elegirCarpeta(_ url: URL) throws {
        let acceso = url.startAccessingSecurityScopedResource()
        defer { if acceso { url.stopAccessingSecurityScopedResource() } }
        let datos = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
        UserDefaults.standard.set(datos, forKey: claveCarpeta)
    }

    private static var carpetaLocal: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Respaldos", isDirectory: true)
    }

    /// Hace el respaldo si hoy todavía no se hizo (o si `forzar`).
    /// Guarda una copia por día dentro de la app (últimos 14 días) y, si elegiste carpeta, otra ahí.
    @MainActor
    @discardableResult
    static func automatico(_ context: ModelContext, forzar: Bool = false) -> String? {
        if !forzar, let u = ultimo, Calendar.current.isDateInToday(u) { return nil }
        do {
            let datos = try generar(context)
            let fm = FileManager.default
            try fm.createDirectory(at: carpetaLocal, withIntermediateDirectories: true)
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd"
            try datos.write(to: carpetaLocal.appendingPathComponent("Dojo-\(f.string(from: Date())).json"), options: .atomic)
            let archivos = (try? fm.contentsOfDirectory(at: carpetaLocal, includingPropertiesForKeys: nil)) ?? []
            for viejo in archivos.sorted(by: { $0.lastPathComponent > $1.lastPathComponent }).dropFirst(14) {
                try? fm.removeItem(at: viejo)
            }
            var aviso: String?
            if let carpeta = carpetaElegida {
                let acceso = carpeta.startAccessingSecurityScopedResource()
                defer { if acceso { carpeta.stopAccessingSecurityScopedResource() } }
                do {
                    try datos.write(to: carpeta.appendingPathComponent(nombreArchivo), options: .atomic)
                } catch {
                    aviso = "No se pudo escribir en la carpeta elegida. Vuelve a elegirla."
                }
            }
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: claveUltimo)
            return aviso
        } catch {
            return "No se pudo crear el respaldo: \(error.localizedDescription)"
        }
    }
}

// MARK: - Documento para exportar

struct ArchivoRespaldo: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var datos: Data

    init(datos: Data) { self.datos = datos }

    init(configuration: ReadConfiguration) throws {
        datos = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: datos)
    }
}

// MARK: - Pantalla de respaldo

struct RespaldoView: View {
    @Environment(\.modelContext) private var context

    @State private var eligiendoCarpeta = false
    @State private var exportando = false
    @State private var documento: ArchivoRespaldo?
    @State private var eligiendoArchivo = false
    @State private var datosARestaurar: Data?
    @State private var aviso: String?
    @State private var refresco = 0

    private var nombreCarpeta: String {
        _ = refresco
        return Respaldo.carpetaElegida?.lastPathComponent ?? "Ninguna"
    }

    private var textoUltimo: String {
        _ = refresco
        guard let u = Respaldo.ultimo else { return "Todavía no se hace" }
        return u.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        List {
            Section {
                fila("Último respaldo", textoUltimo)
                fila("Carpeta", nombreCarpeta)
                Button {
                    eligiendoCarpeta = true
                } label: {
                    Label("Elegir carpeta (iCloud Drive recomendado)", systemImage: "folder.badge.plus")
                }
                Button {
                    aviso = Respaldo.automatico(context, forzar: true) ?? "Respaldo hecho."
                    refresco += 1
                } label: {
                    Label("Respaldar ahora", systemImage: "arrow.clockwise.icloud")
                }
            } header: {
                Text("Automático, una vez al día")
            } footer: {
                Text("Cada día al abrir o salir de Dojo se guarda una copia dentro de la app (últimos 14 días) y otra en la carpeta que elijas. Si eliges una carpeta de iCloud Drive, el respaldo queda fuera del teléfono aunque se borre la app.")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                Button {
                    do {
                        documento = ArchivoRespaldo(datos: try Respaldo.generar(context))
                        exportando = true
                    } catch {
                        aviso = "No se pudo crear el archivo."
                    }
                } label: {
                    Label("Exportar respaldo a Archivos", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) {
                    eligiendoArchivo = true
                } label: {
                    Label("Restaurar desde un respaldo", systemImage: "arrow.counterclockwise")
                }
            } header: {
                Text("Manual")
            } footer: {
                Text("Restaurar reemplaza todo lo que hay ahora en Dojo por el contenido del archivo.")
            }
            .listRowBackground(Tema.tarjeta)

            if let aviso {
                Section {
                    Text(aviso).font(.footnote)
                }
                .listRowBackground(Tema.tarjeta)
            }
        }
        .scrollContentBackground(.hidden)
        .background(FondoAnimado())
        .navigationTitle("Respaldo")
        .fileImporter(isPresented: $eligiendoCarpeta, allowedContentTypes: [.folder]) { resultado in
            switch resultado {
            case .success(let url):
                do {
                    try Respaldo.elegirCarpeta(url)
                    aviso = Respaldo.automatico(context, forzar: true) ?? "Carpeta elegida y respaldo guardado en \(url.lastPathComponent)."
                } catch {
                    aviso = "No se pudo usar esa carpeta."
                }
                refresco += 1
            case .failure:
                break
            }
        }
        .fileExporter(isPresented: $exportando, document: documento, contentType: .json,
                      defaultFilename: "Dojo-respaldo") { resultado in
            if case .success = resultado { aviso = "Respaldo exportado." }
        }
        .sheet(isPresented: $eligiendoArchivo) {
            SelectorRespaldo { datos in
                eligiendoArchivo = false
                datosARestaurar = datos
            }
        }
        .confirmationDialog("¿Reemplazar todo con el respaldo?", isPresented: Binding(
            get: { datosARestaurar != nil },
            set: { if !$0 { datosARestaurar = nil } }
        ), titleVisibility: .visible) {
            Button("Sí, restaurar", role: .destructive) {
                if let datos = datosARestaurar {
                    do {
                        let r = try Respaldo.restaurar(datos, en: context)
                        aviso = "Restaurado el respaldo del \(r.creado.formatted(date: .abbreviated, time: .shortened)): \(r.eventos.count) registros de experiencia."
                    } catch {
                        aviso = "El archivo no es un respaldo válido de Dojo."
                    }
                }
                datosARestaurar = nil
            }
            Button("Cancelar", role: .cancel) { datosARestaurar = nil }
        } message: {
            Text("Lo que hay ahora en Dojo se reemplaza por el contenido del archivo.")
        }
    }

    private func fila(_ titulo: String, _ valor: String) -> some View {
        HStack {
            Text(titulo)
            Spacer()
            Text(valor).foregroundStyle(Tema.tenue)
        }
    }
}

/// Selector de archivo .json para restaurar (separado para no chocar con el selector de carpeta).
private struct SelectorRespaldo: View {
    var alElegir: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var abierto = true
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(error ?? "Elige el archivo Dojo-respaldo.json")
                    .foregroundStyle(error == nil ? Tema.tenue : Color.orange)
                    .multilineTextAlignment(.center)
                Button("Elegir archivo") { abierto = true }
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .fileImporter(isPresented: $abierto, allowedContentTypes: [.json]) { resultado in
                guard case .success(let url) = resultado else { return }
                let acceso = url.startAccessingSecurityScopedResource()
                defer { if acceso { url.stopAccessingSecurityScopedResource() } }
                if let datos = try? Data(contentsOf: url) {
                    alElegir(datos)
                } else {
                    error = "No se pudo leer el archivo."
                }
            }
        }
        .presentationDetents([.medium])
    }
}
