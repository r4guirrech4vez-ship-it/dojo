import SwiftUI
import UIKit
import LocalAuthentication

/// Bloqueo con Face ID (o el código del iPhone) cada vez que se abre o se vuelve a la app.
/// Usa una ventana propia sobre todo lo demás, así también tapa hojas y la cámara abiertas,
/// y la vista previa del selector de apps.
@MainActor
final class Candado: ObservableObject {
    static let shared = Candado()

    @Published private(set) var bloqueado = true
    @Published private(set) var autenticando = false
    @Published var mensaje: String?

    private var ventana: UIWindow?

    func bloquear() {
        bloqueado = true
        mostrarVentana()
    }

    /// Pide Face ID si está bloqueado y no hay una solicitud en curso.
    func desbloquear() {
        guard bloqueado, !autenticando else { return }
        mostrarVentana()
        let contexto = LAContext()
        contexto.localizedCancelTitle = "Cancelar"
        var error: NSError?
        guard contexto.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // El iPhone no tiene código ni Face ID configurado: no hay con qué proteger.
            mensaje = "Activa un código en tu iPhone para proteger Dojo."
            abrir()
            return
        }
        autenticando = true
        mensaje = nil
        contexto.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloquear Dojo") { ok, _ in
            Task { @MainActor in
                self.autenticando = false
                if ok {
                    self.abrir()
                } else {
                    self.mensaje = "No se pudo comprobar tu identidad."
                }
            }
        }
    }

    private func abrir() {
        bloqueado = false
        ventana?.isHidden = true
        // Los permisos se piden recién desbloqueado, para no chocar con Face ID.
        Notifier.pedirPermiso()
        Ubicador.shared.pedirPermiso()
    }

    private func mostrarVentana() {
        if ventana == nil {
            let escenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            guard let escena = escenas.first(where: { $0.activationState == .foregroundActive }) ?? escenas.first else { return }
            let w = UIWindow(windowScene: escena)
            w.windowLevel = .alert + 1
            let host = UIHostingController(rootView: PantallaCandado(candado: self))
            host.view.backgroundColor = .black
            w.rootViewController = host
            ventana = w
        }
        ventana?.isHidden = false
    }
}

struct PantallaCandado: View {
    @ObservedObject var candado: Candado
    @State private var brillo = false

    var body: some View {
        ZStack {
            FondoAnimado()
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Tema.dorado)
                    .shadow(color: Tema.dorado.opacity(brillo ? 0.8 : 0.2), radius: brillo ? 24 : 8)
                Text("Dojo")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text("Protegido con Face ID")
                    .font(.subheadline)
                    .foregroundStyle(Tema.tenue)
                if let mensaje = candado.mensaje {
                    Text(mensaje)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                Spacer()
                Button {
                    candado.desbloquear()
                } label: {
                    Label("Desbloquear", systemImage: "faceid")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Tema.dorado, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 36)
                .padding(.bottom, 40)
                .disabled(candado.autenticando)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                brillo = true
            }
        }
    }
}
