//
//  ContentView.swift
//  NotificaFofoca
//
//  Created by Marcos Albuquerque on 13/10/25.
//

import SwiftUI
import UserNotifications
import CloudKit

struct ContentView: View {
    @State private var novaFofoca = ""
    @State private var fofocas: [String] = []
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Notifica Fofoca")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                HStack(spacing: 12) {
                    TextField("Digite uma nova fofoca...", text: $novaFofoca)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 20)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .font(.system(size: 18))
                    
                    Button(action: adicionarFofoca) {
                        Image(systemName: "paperplane.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding(14)
                            .background(Color.pink)
                            .clipShape(Circle())
                            .shadow(radius: 3)
                    }
                    .disabled(novaFofoca.isEmpty)
                }
                .padding(.horizontal)
                
                List {
                    ForEach(fofocas, id: \.self) { fofoca in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .foregroundColor(.pink)
                                .padding(.horizontal)
                            Text(fofoca)
                                .font(.system(size: 17))
                            Spacer()
                        }
                        .padding(.vertical, 20)
                        .listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20))
                        .listRowSeparator(.hidden)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemGray6))
                        )
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: removerFofoca)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .padding()
        }
        .task {
            do {
                let request = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
                print(request ? "Permissão aprovada" : "Permissão negada")
            } catch {
                print("Falha ao pedir solicitação \(error.localizedDescription)")
            }
            
            // Carrega as fofocas do CloudKit
            await buscarFofocas()
        }
    }
    
    func adicionarFofoca() {
        guard !novaFofoca.isEmpty else { return }
        
        withAnimation {
            let subscription = CKQuerySubscription(
                recordType: "Fofoca",
                predicate: NSPredicate(value: true),
                subscriptionID: subscriptionID,
                options: .firesOnRecordCreation
            )
            
            let notificationInfo = CKSubscription.NotificationInfo()
            notificationInfo.title = "Fofoca fresca!"
            notificationInfo.alertBody = "\(novaFofoca)"
            notificationInfo.shouldBadge = true
            notificationInfo.soundName = "default"
            subscription.notificationInfo = notificationInfo
            
            CKContainer.default().publicCloudDatabase.save(subscription) { savedSubscription, error in
                if let error = error {
                    print("Erro ao criar inscrição: \(error)")
                } else {
                    print("Inscrição criada com sucesso!")
                }
            }
            
            let record = CKRecord(recordType: "Fofoca")
            record["mensagem"] = novaFofoca
            
            CKContainer.default().publicCloudDatabase.save(record) { saved, error in
                if let error = error {
                    print("Erro ao salvar record: \(error)")
                } else {
                    print("Record criado, subscription deve disparar push!")
                }
                
                if let savedRecord = saved,
                   let mensagem = savedRecord["mensagem"] as? String {
                    DispatchQueue.main.async {
                        self.fofocas.insert(mensagem, at: 0)
                        self.novaFofoca = ""
                    }
                }
            }
            
            novaFofoca = ""
        }
    }

    
    func buscarFofocas() async {
        let database = CKContainer.default().publicCloudDatabase
        let query = CKQuery(recordType: "Fofoca", predicate: NSPredicate(value: true))

        query.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let operation = CKQueryOperation(query: query)
        
        var resultados: [String] = []
        
        operation.recordMatchedBlock = { recordID, result in
            switch result {
            case .success(let record):
                if let mensagem = record["mensagem"] as? String {
                    resultados.append(mensagem)
                }
            case .failure(let error):
                print("Erro ao buscar record \(recordID): \(error.localizedDescription)")
            }
        }
        
        operation.queryResultBlock = { result in
            switch result {
            case .success(_):
                DispatchQueue.main.async {
                    self.fofocas = resultados // já estão na ordem desejada
                }
            case .failure(let error):
                print("Erro ao concluir busca: \(error.localizedDescription)")
            }
        }
        
        database.add(operation)
    }

    
    func removerFofoca(at offsets: IndexSet) {
        withAnimation {
            fofocas.remove(atOffsets: offsets)
        }
    }
}

#Preview {
    ContentView()
}
