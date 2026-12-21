import Flutter
import UIKit

final class NativeTabBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeTabBarView(
      frame: frame,
      viewId: viewId,
      args: args as? [String: Any] ?? [:],
      messenger: messenger)
  }
}

final class NativeTabBarView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container: UIView
  private let tabBar = UITabBar(frame: .zero)
  private let channel: FlutterMethodChannel
  private var labels: [String] = []
  private var icons: [Data] = []
  private var activeIcons: [Data] = []

  init(frame: CGRect, viewId: Int64, args: [String: Any], messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(
      name: "eguard/native_tab_bar_\(viewId)",
      binaryMessenger: messenger)
    super.init()

    container.backgroundColor = .clear
    tabBar.translatesAutoresizingMaskIntoConstraints = false
    tabBar.delegate = self
    container.addSubview(tabBar)
    NSLayoutConstraint.activate([
      tabBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      tabBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      tabBar.topAnchor.constraint(equalTo: container.topAnchor),
      tabBar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    apply(args)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "update" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.apply(call.arguments as? [String: Any] ?? [:])
      result(nil)
    }
  }

  func view() -> UIView { container }

  private func apply(_ args: [String: Any]) {
    let nextLabels = args["labels"] as? [String] ?? labels
    let nextIcons = (args["icons"] as? [FlutterStandardTypedData])?.map(\.data) ?? icons
    let nextActive =
      (args["activeIcons"] as? [FlutterStandardTypedData])?.map(\.data) ?? activeIcons

    if nextLabels != labels || nextIcons != icons || nextActive != activeIcons
      || tabBar.items == nil
    {
      labels = nextLabels
      icons = nextIcons
      activeIcons = nextActive
      tabBar.items = labels.indices.map { index in
        UITabBarItem(
          title: labels[index],
          image: Self.template(icons, index),
          selectedImage: Self.template(activeIcons, index))
      }
    }

    if let badges = args["badges"] as? [String], let items = tabBar.items {
      for (index, item) in items.enumerated() {
        let badge = badges.indices.contains(index) ? badges[index] : ""
        item.badgeValue = badge.isEmpty ? nil : badge
      }
    }
    if let color = args["selectedColor"] as? NSNumber {
      tabBar.tintColor = Self.color(argb: color)
    }
    if let color = args["unselectedColor"] as? NSNumber {
      tabBar.unselectedItemTintColor = Self.color(argb: color)
    }
    if let dark = args["dark"] as? Bool {
      container.overrideUserInterfaceStyle = dark ? .dark : .light
    }
    if let index = (args["index"] as? NSNumber)?.intValue,
      let items = tabBar.items,
      items.indices.contains(index),
      tabBar.selectedItem !== items[index]
    {
      tabBar.selectedItem = items[index]
    }
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    guard let index = tabBar.items?.firstIndex(of: item) else { return }
    channel.invokeMethod("selected", arguments: ["index": index])
  }

  private static func template(_ images: [Data], _ index: Int) -> UIImage? {
    guard images.indices.contains(index) else { return nil }
    return UIImage(data: images[index], scale: 3)?.withRenderingMode(.alwaysTemplate)
  }

  private static func color(argb: NSNumber) -> UIColor {
    let value = UInt32(truncatingIfNeeded: argb.int64Value)
    return UIColor(
      red: CGFloat((value >> 16) & 0xFF) / 255,
      green: CGFloat((value >> 8) & 0xFF) / 255,
      blue: CGFloat(value & 0xFF) / 255,
      alpha: CGFloat((value >> 24) & 0xFF) / 255)
  }
}
