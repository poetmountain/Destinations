//
//  ColorDetailViewController.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

@Observable
final class ColorDetailInterfaceState: DestinationStateable, AppDestinationTypes {

    enum Events: EventTypeable, Equatable {

        var rawValue: String {
            ""
        }
    }

    typealias Destination = ControllerDestination<ColorDetailViewController, Events, DestinationType, AppContentType, TabType, InteractorType>

    var destination: Destination

    var stateModel: ColorDetailState

    init(destination: Destination, state: ColorDetailState) {
        self.destination = destination
        self.stateModel = state
    }
}

final class ColorDetailViewController: UIViewController, ControllerDestinationInterfacing, AppDestinationTypes {

    typealias EventType = ColorDetailInterfaceState.Events
    typealias InteractorType = ColorDetailInterfaceState.InteractorType
    typealias Destination = ColorDetailInterfaceState.Destination

    var destinationState: ColorDetailInterfaceState

    init(destination: Destination, state: ColorDetailState) {
        self.destinationState = ColorDetailInterfaceState(destination: destination, state: state)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground

        let nameLabel = UILabel()
        nameLabel.text = "Color \(stateModel.colorModel?.name ?? "")"

        let circleSize: CGFloat = 200
        let circleView = UIView()
        circleView.backgroundColor = stateModel.colorModel?.color ?? .black
        circleView.layer.cornerRadius = circleSize / 2

        let stackView = UIStackView(arrangedSubviews: [nameLabel, circleView])
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 8

        view.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            circleView.widthAnchor.constraint(equalToConstant: circleSize),
            circleView.heightAnchor.constraint(equalToConstant: circleSize),
            stackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

}
