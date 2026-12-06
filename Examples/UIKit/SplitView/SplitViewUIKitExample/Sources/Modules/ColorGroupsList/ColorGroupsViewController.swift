//
//  ColorGroupsViewController.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

@Observable
final class ColorGroupsListInterfaceState: DestinationStateable, AppDestinationTypes {

    @AutoCaseIterable
    enum Events: EventTypeable {
        case group
        case retrieveInitialGroups

        var rawValue: String {
            switch self {
                case .group:
                    return "group"
                case .retrieveInitialGroups:
                    return "retrieveInitialGroups"
            }
        }

        static func == (lhs: Events, rhs: Events) -> Bool {
            return lhs.rawValue == rhs.rawValue
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(rawValue)
        }
    }

    enum InteractorType: InteractorTypeable {
        case colorGroups
    }

    typealias Destination = ControllerDestination<ColorGroupsViewController, Events, DestinationType, AppContentType, TabType, InteractorType>

    var destination: Destination

    var stateModel: (any ColorGroupsListStateModeling)

    init(destination: Destination, state: (any ColorGroupsListStateModeling)) {
        self.destination = destination
        self.stateModel = state
    }
}

final class ColorGroupsViewController: UIViewController, UICollectionViewDelegate, ControllerDestinationInterfacing, AppDestinationTypes {

    typealias EventType = ColorGroupsListInterfaceState.Events
    typealias InteractorType = ColorGroupsListInterfaceState.InteractorType
    typealias Destination = ColorGroupsListInterfaceState.Destination

    private enum Section: Equatable, Hashable {
        case groups
    }

    private typealias DataSource = UICollectionViewDiffableDataSource<Section, ColorGroupViewModel>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, ColorGroupViewModel>

    lazy private var dataSource = makeDataSource()

    lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewCompositionalLayout.list(using: UICollectionLayoutListConfiguration(appearance: .sidebar))
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        return collectionView
    }()

    var destinationState: ColorGroupsListInterfaceState

    init(destination: Destination, state: (any ColorGroupsListStateModeling)) {
        self.destinationState = ColorGroupsListInterfaceState(destination: destination, state: state)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Colors"
        setupUI()
        collectionView.dataSource = dataSource
        updateItems(items: stateModel.items)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        // when the split view is collapsed this list is shown on its own, so clear the selection when the user comes back to it
        if splitViewController?.isCollapsed == true, let selectedIndexPath = collectionView.indexPathsForSelectedItems?.first {
            collectionView.deselectItem(at: selectedIndexPath, animated: animated)
        }
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground

        view.addSubview(collectionView)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.delegate = self

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    func updateItems(items: [ColorGroupViewModel]) {
        var snapshot = Snapshot()
        snapshot.appendSections([.groups])
        snapshot.appendItems(items, toSection: .groups)
        dataSource.apply(snapshot, animatingDifferences: true)
    }

    private func makeDataSource() -> DataSource {
        let cellRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, ColorGroupViewModel> { cell, indexPath, group in
            var content = cell.defaultContentConfiguration()
            content.text = group.name
            cell.contentConfiguration = content
        }

        return DataSource(collectionView: collectionView) { collectionView, indexPath, group in
            collectionView.dequeueConfiguredReusableCell(using: cellRegistration, for: indexPath, item: group)
        }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let group = stateModel.items[safe: indexPath.item] else { return }
        stateModel.handleEvent(.group, content: .colorGroup(model: group))
    }

}
