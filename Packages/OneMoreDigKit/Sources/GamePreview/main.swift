// GameScene を Simulator なしで描画し、PNG に保存する。
// 使い方: swift run GamePreview <出力先.png>
import Foundation
import GameRendering
import ImageIO
import Metal
import SpriteKit
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else { fail("usage: GamePreview <output.png>") }
let output = URL(fileURLWithPath: CommandLine.arguments[1])

guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
    fail("Metal is not available")
}

let size = GameScene.defaultSize
let width = Int(size.width)
let height = Int(size.height)
let bytesPerRow = width * 4

let descriptor = MTLTextureDescriptor.texture2DDescriptor(
    pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false
)
descriptor.usage = [.renderTarget, .shaderRead]
descriptor.storageMode = .shared
guard let texture = device.makeTexture(descriptor: descriptor),
      let commandBuffer = queue.makeCommandBuffer()
else { fail("could not create Metal resources") }

let pass = MTLRenderPassDescriptor()
pass.colorAttachments[0].texture = texture
pass.colorAttachments[0].loadAction = .clear
pass.colorAttachments[0].storeAction = .store

let scene = GameScene(size: size)
// SKRenderer は背景色を塗らないことがあるため、クリア色をシーンに合わせる。
if let background = scene.backgroundColor.usingColorSpace(.sRGB) {
    pass.colorAttachments[0].clearColor = MTLClearColor(
        red: background.redComponent, green: background.greenComponent,
        blue: background.blueComponent, alpha: 1
    )
}

let renderer = SKRenderer(device: device)
renderer.scene = scene
renderer.update(atTime: 0)
renderer.render(
    withViewport: CGRect(origin: .zero, size: size),
    commandBuffer: commandBuffer,
    renderPassDescriptor: pass
)
commandBuffer.commit()
commandBuffer.waitUntilCompleted()
guard commandBuffer.status == .completed else { fail("rendering failed") }

var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
texture.getBytes(
    &pixels, bytesPerRow: bytesPerRow,
    from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0
)

let bitmapInfo: CGBitmapInfo = [
    .byteOrder32Little, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue),
]
guard let provider = CGDataProvider(data: Data(pixels) as CFData),
      let image = CGImage(
          width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
          bytesPerRow: bytesPerRow, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: bitmapInfo,
          provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
      ),
      let destination = CGImageDestinationCreateWithURL(
          output as CFURL, UTType.png.identifier as CFString, 1, nil
      )
else { fail("could not create the image") }
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { fail("could not write \(output.path)") }
print(output.path)
