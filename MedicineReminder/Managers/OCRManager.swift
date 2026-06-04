import Foundation
import Vision
import AppKit

class OCRManager {
    static let shared = OCRManager()
    
    private init() {}
    
    func recognizeText(from image: NSImage, completion: @escaping (String) -> Void) {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            completion("")
            return
        }
        
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNRecognizeTextRequest { request, error in
            guard error == nil else {
                print("OCR Error: \(error!)")
                completion("")
                return
            }
            
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                completion("")
                return
            }
            
            let recognizedText = observations.compactMap { observation in
                observation.topCandidates(1).first?.string
            }.joined(separator: "\n")
            
            completion(recognizedText)
        }
        
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try requestHandler.perform([request])
            } catch {
                print("OCR Request Error: \(error)")
                DispatchQueue.main.async {
                    completion("")
                }
            }
        }
    }
    
    func parseMedicineInfo(from text: String) -> (name: String, dosage: String, notes: String) {
        var name = ""
        var dosage = ""
        var notes = text
        
        let lines = text.components(separatedBy: .newlines)
        
        let nameKeywords = ["通用名", "商品名", "名称", "品名", "药名"]
        let dosageKeywords = ["规格", "剂量", "用法", "用量", "口服", "mg", "g", "ml", "片", "粒", "袋"]
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.isEmpty { continue }
            
            for keyword in nameKeywords {
                if trimmedLine.contains(keyword) {
                    let components = trimmedLine.components(separatedBy: CharacterSet(charactersIn: ":："))
                    if components.count > 1 {
                        name = components[1].trimmingCharacters(in: .whitespacesAndNewlines)
                        break
                    }
                }
            }
            
            if name.isEmpty && trimmedLine.count >= 2 && trimmedLine.count <= 10 {
                if trimmedLine.contains("片") || trimmedLine.contains("胶囊") || trimmedLine.contains("颗粒") {
                    name = trimmedLine
                }
            }
            
            for keyword in dosageKeywords {
                if trimmedLine.lowercased().contains(keyword.lowercased()) {
                    if dosage.isEmpty {
                        dosage = trimmedLine
                    } else {
                        dosage += " " + trimmedLine
                    }
                    break
                }
            }
        }
        
        if name.isEmpty && !lines.isEmpty {
            name = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        
        return (name, dosage, notes)
    }
}
