//
//  NotificaFofocaApp.swift
//  NotificaFofoca
//
//  Created by Marcos Albuquerque on 13/10/25.
//

import SwiftUI

@main
struct NotificaFofocaApp: App {
    @UIApplicationDelegateAdaptor var appDelegate: CustomAppDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    appDelegate.app = self
                }
        }
    }
}
