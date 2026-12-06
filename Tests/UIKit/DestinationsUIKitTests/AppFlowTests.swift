//
//  AppFlowTests.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import DestinationsUIKit
@testable import Destinations

@MainActor final class AppFlowTests: XCTestCase, DestinationTypes {
    typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>
        
    let testDestinations = TestDestinations()

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }
    
    override func tearDown() async throws {
        sceneDelegate?.navigationController.setViewControllers([], animated: false)
        sceneDelegate?.navigationController = UINavigationController()
        sceneDelegate?.window?.rootViewController = sceneDelegate?.createRootViewController()

    }


    func test_show_colors_VC() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = testDestinations.buildAppFlow(startingDestination: startingDestination, navigationController: baseController)
        appFlow.start()
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = try? XCTUnwrap(currentDestination.currentController() as? TestColorsViewController, "couldn't find colors vc") {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.3)

            XCTAssert(currentDestination.type == .colorsList)
            
            if let items = controller.modelItems() {
                XCTAssert(items.count == 3, "expected 3 items, got \(items.count)")
            } else {
                XCTFail("No interactor found")
            }
            
            
        } else {
            XCTFail("no current destination, expected .colorsList")
        }
    }
    
    func test_request_more_colors() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = testDestinations.buildAppFlow(startingDestination: startingDestination, navigationController: baseController)
        appFlow.start()
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable, let controller = try? XCTUnwrap(currentDestination.currentController() as? TestColorsViewController, "couldn't find colors vc") {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.1)

            controller.requestMoreButtonAction()
            wait(timeout: 0.1)

            let newCount = controller.modelItems()?.count ?? 0
            XCTAssert(newCount == 5, "expected 5 items, got \(newCount)")

        } else {
            XCTFail("no current controller")
        }

    }

    func test_navbar_move_to_detail_VC() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)
        let appFlow = testDestinations.buildAppFlow(startingDestination: startingDestination, navigationController: baseController)
        appFlow.start()
        
        wait(timeout: 0.1)
        
        moveToDetailView(startingType: .colorsList, appFlow: appFlow)
    }
    
    func test_presentation_appearance_methods() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = testDestinations.buildAppFlow(startingDestination: startingDestination, navigationController: baseController)
        appFlow.start()
        
        wait(timeout: 0.3)
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)
        
        wait(timeout: 0.3)
        
        if let presentedDestination = appFlow.currentDestination as? ColorDetailViewController.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }

        // old destination presented by path should have "wasActive" as false
        let destinationsCount = appFlow.activeDestinations.count
        if let oldDestination = appFlow.activeDestinations[destinationsCount-2] as? ColorDetailViewController.Destination, let oldState = oldDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(oldState.didDisappear)
            XCTAssertFalse(oldState.isVisible)
            XCTAssertFalse(oldState.wasVisible)
        } else {
            XCTFail()
        }
        
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))

        wait(timeout: 0.1)

        if let presentedDestination = appFlow.currentDestination as? ColorDetailViewController.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }
        
        // single addition should have "wasActive" as true
        if let oldDestination = appFlow.activeDestinations[appFlow.activeDestinations.count-2] as? ColorDetailViewController.Destination, let oldState = oldDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(oldState.didDisappear)
            XCTAssertFalse(oldState.isVisible)
            XCTAssertTrue(oldState.wasVisible)
        } else {
            XCTFail()
        }
        
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .yellow, name: "yellow")), assistantType: .basic))
        
        wait(timeout: 0.1)

        if let presentedDestination = appFlow.currentDestination as? ColorDetailViewController.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }
    }
    
    func test_navbar_move_back_from_detail_to_parent_VC() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
                
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)
        let appFlow = testDestinations.buildAppFlow(startingDestination: startingDestination, navigationController: baseController)
        appFlow.start()
        
        wait(timeout: 0.1)
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = currentDestination.currentController() as? TestColorsViewController, currentDestination.type == .colorsList {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.1)

            let indexpath = IndexPath(item: 1, section: 0)
            controller.selectCell(at: indexpath)
            
            wait(timeout: 0.7)
            
            if let detailDestination = appFlow.currentDestination as? any ControllerDestinationable, let detailController = try? XCTUnwrap(detailDestination.currentController() as? ColorDetailViewController, "couldn't find color detail vc") {
                detailController.prepareForFirstAppearance()

                wait(timeout: 0.3)
                            
                let goBackAction = PresentationConfiguration(presentationType: .navigationStack(type: .goBack), actionType: .systemNavigation, assistantType: .basic)
                goBackAction.currentDestinationID = detailDestination.id
                appFlow.presentDestination(configuration: goBackAction)

                if let newDestination = appFlow.activeDestinations.last as? any ControllerDestinationable & DestinationTypeable {
                    if let newController = try? XCTUnwrap(newDestination.currentController() as? TestColorsViewController, "couldn't find colors vc") {
                        newController.prepareForFirstAppearance()
                        wait(timeout: 0.3)
                        XCTAssert(newDestination.type == .colorsList, "expected current type list, but got \(newDestination.type) instead")
                        
                        XCTAssertTrue(type(of: newController) == TestColorsViewController.self, "expected current controller to be ColorsVC, got \(type(of: newController))")
                    }
                } else {
                    XCTFail("no new controller found")
                }

            } else {
                XCTFail("no new controller found")
            }
            

            
        } else {
            XCTFail("no current destination, expected .colorsList")
        }
    }
    
    func test_tabbar_move_to_detail_VC() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        

        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startPath: [DestinationPresentation<DestinationType, AppContentType, TabType>] = [
            DestinationPresentation<DestinationType, AppContentType, TabType>(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()
        let navProvider = NavigationControllerProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider,
            .navController: navProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        
        wait(timeout: 0.3)
        
        appFlow.presentDestination(configuration: DestinationPresentation<DestinationType, AppContentType, TabType>(destinationType: .colorsList, presentationType: .tabBar(tab: .palettes), assistantType: .basic))
        
        wait(timeout: 0.3)
        
        moveToDetailView(startingType: startingType, appFlow: appFlow)
        
        if let tabDestination = appFlow.rootDestination as? any TabBarControllerDestinationable<DestinationType, ContentType, TabType>, let navDestinationID = tabDestination.destinationIDsForTabs[TabType.palettes] {
            XCTAssert(appFlow.currentDestination?.parentDestinationID() == navDestinationID, "expected parent UUID to equal nav controller \(navDestinationID), got \(String(describing: appFlow.currentDestination?.parentDestinationID()))")
        }
        
  
    }
    
    func test_tabbar_pass_model_in_tab() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()
        let navProvider = NavigationControllerProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider,
            .navController: navProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        let detailColor = ColorViewModel(colorID: UUID(), color: .red, name: "red")
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: detailColor), assistantType: .basic)
   
        wait(timeout: 0.3)
        
        appFlow.presentDestination(configuration: DestinationPresentation<DestinationType, AppContentType, TabType>(destinationType: .colorsList, presentationType: .tabBar(tab: .palettes), assistantType: .basic))
        
        wait(timeout: 0.3)
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = currentDestination.currentController() as? TestColorsViewController {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.1)

            appFlow.presentDestination(configuration: colorSelection)
            
            wait(timeout: 0.3)

            if let newDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable {
                XCTAssert(newDestination.type == .colorDetail, "expected current type detail, but got \(newDestination.type) instead")
                
                
                if let newDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable {
                    if let newController = try? XCTUnwrap(newDestination.currentController() as? ColorDetailViewController, "couldn't find colorDetail") {
     
                        newController.prepareForFirstAppearance()
                        
     
                        if let tabDestination = appFlow.findTabBarInViewHierarchy(currentDestination: newDestination), let tabController = try? XCTUnwrap(tabDestination.currentController() as? AppTabBarController, "couldn't find tab controller") {
    

                            XCTAssert(tabController.selectedIndex == tabController.tabIndex(for: AppTabType.palettes), "expected Palettes tab selected, but found \(tabController.selectedIndex)")
                            XCTAssert(tabController.currentController(for: AppTabType.palettes) is ColorDetailViewController, "expected ColorDetailVC for palettes tab, found \(String(describing: tabController.destination().destinationIDsForTabs[AppTabType.palettes]))")
                            
                            if let detailController = try? XCTUnwrap(tabController.currentController(for: AppTabType.palettes) as? ColorDetailViewController, "couldn't find tab detail controller") {
                                let detailState = detailController.destinationState.stateModel
                                XCTAssert(detailState.colorModel == detailColor, "expected \(detailColor), got \(String(describing: detailState.colorModel))")
                            }

                        }
                        
                    }
                }
                

            } else {
                XCTFail("no tapped model found")
            }
        } else {
            XCTFail("expected current destination to be TestColors, found \(String(describing: appFlow.currentDestination?.type)) instead")
        }
    }
    
    
    func test_switch_tab() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        
        wait(timeout: 0.3)
        
        // switch tab to Home
        appFlow.presentDestination(configuration: PresentationConfiguration(presentationType: .tabBar(tab: .home), assistantType: .basic))

        XCTAssertEqual(appFlow.currentDestination?.type, .home)

    }


    func test_switch_tab_via_user_tap() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        wait(timeout: 0.3)

        guard let currentControllerDestination = appFlow.currentDestination as? any ControllerDestinationable<RouteDestinationType, AppContentType, AppTabType>,
              let tabDestination = appFlow.findTabBarInViewHierarchy(currentDestination: currentControllerDestination),
              let tabController = tabDestination.currentController() as? AppTabBarController,
              let homeIndex = tabController.tabIndex(for: .home),
              let homeViewController = tabController.viewControllers?[safe: homeIndex] else {
            XCTFail("couldn't resolve tab controller or home view controller")
            return
        }

        // we're simulating a user tap here by changing the selectedIndex and invoking the selection delegate
        tabController.selectedIndex = homeIndex
        tabController.delegate?.tabBarController?(tabController, didSelect: homeViewController)

        XCTAssertEqual(appFlow.currentDestination?.type, .home, "expected currentDestination to be .home after user tap, got \(String(describing: appFlow.currentDestination?.type))")
        XCTAssertEqual(tabDestination.selectedTab.type, .home, "expected destination's selectedTab to be .home, got \(tabDestination.selectedTab.type)")
    }



    func test_replace_destination_in_tab_controller() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        
        wait(timeout: 0.3)
        
        // switch tab to Home
        appFlow.presentDestination(configuration: PresentationConfiguration(presentationType: .tabBar(tab: .home), assistantType: .basic))
                
        wait(timeout: 0.3)

        
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
              
        wait(timeout: 0.5)
        
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .colorDetail }), 1)
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .home }), 0)
        
    }
    
    
    func test_replace_destination_in_splitview_controller() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let startProvider = StartProvider()
        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let splitViewProvider = SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail])
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: startProvider,
            .splitView: splitViewProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
                
        // replace Destination in detail column
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
                            
        // SplitView started with one colorDetail as the column's root, so presenting a new colorDetail in that column should replace it
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .colorDetail }), 1)
        
    }
    
    
    func test_splitview_flow_becomes_delegate_when_none_is_assigned() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .splitView: SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail]),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        guard let splitViewController = (appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any ControllerDestinationable)?.currentController() as? UISplitViewController else {
            XCTFail("Expected a split view controller")
            return
        }

        XCTAssertTrue(splitViewController.delegate === appFlow, "Expected the Flow to become the split view controller's delegate")
    }

    func test_splitview_keeps_app_delegate() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let appDelegate = TestSplitViewDelegate()
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .splitView: SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail], splitViewDelegate: appDelegate),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        guard let splitViewController = (appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any ControllerDestinationable)?.currentController() as? UISplitViewController else {
            XCTFail("Expected a split view controller")
            return
        }

        XCTAssertTrue(splitViewController.delegate === appDelegate, "Expected the app's delegate not to be replaced")
    }

    func test_splitview_back_navigation_updates_current_destination_when_collapsed() {
        assertCollapsedBackNavigationUpdatesCurrentDestination(splitViewDelegate: nil)
    }

    func test_splitview_back_navigation_updates_current_destination_with_app_delegate() {
        // the app's delegate keeps the current Destination in sync by calling updateCurrentDestinationForVisibleColumn()
        let appDelegate = TestSplitViewDelegate()
        assertCollapsedBackNavigationUpdatesCurrentDestination(splitViewDelegate: appDelegate)
    }

    private func assertCollapsedBackNavigationUpdatesCurrentDestination(splitViewDelegate: (any UISplitViewControllerDelegate)?) {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .splitView: SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail], splitViewDelegate: splitViewDelegate),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        // a compact width collapses the split view
        sceneDelegate.rootController?.traitOverrides.horizontalSizeClass = .compact

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        wait(timeout: 0.5)

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any SplitViewControllerDestinationable<DestinationType, ContentType, TabType>, let splitViewController = splitViewDestination.currentController() else {
            XCTFail("Expected a split view")
            return
        }
        XCTAssertTrue(splitViewController.isCollapsed, "Expected the split view to be collapsed")

        // present a color in the secondary column, which is shown on top of the collapsed stack
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        wait(timeout: 1.0)
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)

        // go back to the primary column, as with the system back button
        splitViewController.show(.primary)
        wait(timeout: 1.0)

        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList, "Expected the primary column's Destination to become current, but found \(String(describing: appFlow.currentDestination?.type))")
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.type, .colorsList)
    }

    func test_splitview_sync_keeps_sheet_presented_over_collapsed_split_view_current() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .splitView: SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail]),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        // a compact width collapses the split view
        sceneDelegate.rootController?.traitOverrides.horizontalSizeClass = .compact

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        wait(timeout: 0.5)

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any SplitViewControllerDestinationable<DestinationType, ContentType, TabType>, let splitViewController = splitViewDestination.currentController() else {
            XCTFail("Expected a split view")
            return
        }
        XCTAssertTrue(splitViewController.isCollapsed, "Expected the split view to be collapsed")

        // present a sheet over the split view
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .sheet(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        wait(timeout: 1.0)

        guard let sheetDestination = appFlow.currentDestination else {
            XCTFail("Expected the sheet's Destination to be current")
            return
        }
        XCTAssertNil(splitViewDestination.column(containing: sheetDestination.id), "Expected the sheet's Destination to be outside the split view")

        // simulate the split view's visible column changing while the sheet is still active, such as when it collapses after iPhone Duo is folded
        splitViewController.show(.primary)
        splitViewDestination.updateCurrentDestinationForVisibleColumn()
        wait(timeout: 1.0)

        XCTAssertEqual(appFlow.currentDestination?.id, sheetDestination.id, "Expected the sheet's Destination to remain current, but found \(String(describing: appFlow.currentDestination?.type))")
    }

    func test_splitview_presentation_removes_replaced_column_destination() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .splitView, presentationType: .addToCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .splitView: SplitViewProvider(initialContent: [.primary: .colorsList, .secondary: .colorDetail]),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .sheet, .tabBar(tabs: []), .colorNav, .swiftUI])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        wait(timeout: 0.5)

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any SplitViewControllerDestinationable<DestinationType, ContentType, TabType> else {
            XCTFail("Expected a split view")
            return
        }
        let initialDetailID = splitViewDestination.currentDestination(for: .secondary)?.id

        // present two colors in the secondary column, each replacing the previous one
        for color in [ColorViewModel(color: .green, name: "green"), ColorViewModel(color: .blue, name: "blue")] {
            appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)), contentType: .color(model: color), assistantType: .basic))
            wait(timeout: 0.5)
        }

        let detailDestinations = appFlow.activeDestinations.filter { $0.type == .colorDetail }
        XCTAssertEqual(detailDestinations.count, 1, "Expected only the last presented color detail to remain in the Flow, but found \(detailDestinations.count)")
        XCTAssertEqual(detailDestinations.first?.id, splitViewDestination.currentDestination(for: .secondary)?.id)
        XCTAssertFalse(appFlow.activeDestinations.contains { $0.id == initialDetailID })
        XCTAssertEqual(splitViewDestination.childDestinations().count, 2)
    }

    func test_replace_destination_in_navigation_stack() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)
        
        let colorsListRetrieveAction = InteractorConfiguration<TestColorsListInterfaceState.InteractorType, TestColorsDatasource>(interactorType: .colors, actionType: .retrieve, assistantType: .custom(TestColorsInteractorAssistant()))
        let colorsListMoreButtonAction = InteractorConfiguration<TestColorsListInterfaceState.InteractorType, TestColorsDatasource>(interactorType: .colors, actionType: .paginate, assistantType: .custom(TestColorsInteractorAssistant()))
        let colorsListProvider = TestColorsListProvider(interactorsData: [.retrieveInitialColors: colorsListRetrieveAction, .moreButton: colorsListMoreButtonAction])
        
        let colorDetailProvider = ColorDetailProvider()
        let homeProvider = HomeProvider()
        let tabBarProvider = TestTabBarProvider()
        let navProvider = NavigationControllerProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            startingType: tabBarProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .home: homeProvider,
            .navController: navProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        
        wait(timeout: 0.1)
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = currentDestination.currentController() as? TestColorsViewController {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.1)

            let pickColor = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)
            appFlow.presentDestination(configuration: pickColor)
            
            wait(timeout: 0.3)

            if let newDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable {
                XCTAssert(newDestination.type == .colorDetail, "expected current type detail, but got \(newDestination.type) instead")
                
                wait(timeout: 0.7)
                
                if let newDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable {
                    if let newController = try? XCTUnwrap(newDestination.currentController() as? ColorDetailViewController, "couldn't find colorDetail") {
                        
                        newController.prepareForFirstAppearance()
                        wait(timeout: 0.7)
                        
                        newController.handleDetailTap()
                        wait(timeout: 1.0)
                        
                        let detailCount = appFlow.activeDestinations.count(where: { $0.type == .colorDetail })
                        XCTAssertEqual(detailCount, 1, "Expected activeDestinationsn to contain one instance of type .colorDetail, but found \(detailCount)")
                        
                        // The remaining .colorDetail Destination should be the new Destination, not the old one
                        let detail = appFlow.activeDestinations.first(where: { $0.type == .colorDetail })
                        XCTAssertEqual(detail?.id, newDestination.id)
                        
                    }
                }
                

            } else {
                XCTFail("no tapped model found")
            }
        } else {
            XCTFail("expected \(startingType) to be TestColorsViewController, found \(String(describing: appFlow.currentDestination?.type)) instead")
        }
    }
    
    
    func test_moveBackInNavigationStack() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let startProvider = StartProvider()
        let colorsListProvider = TestColorsListProvider()
        let colorDetailProvider = ColorDetailProvider()
        let navProvider = NavigationControllerProvider()
        let homeProvider = HomeProvider()
        
        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: startProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .navController: navProvider,
            .home: homeProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")
        
        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .swiftUI, .tabBar(tabs: []), .sheet, .colorNav])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        
        guard let navDestination = appFlow.rootDestination as? any NavigatingControllerDestinationable<DestinationType, AppContentType, TabType> else {
            XCTFail("Could not find Navigation Controller destination")
            return
        }

        let home = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present), assistantType: .basic))
        wait(timeout: 0.3)


        guard appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic)) != nil else {
            XCTFail("Destination was not presented")
            return
        }
        wait(timeout: 0.3)

        let secondaryDestination = navDestination.currentChildDestination() as? any ControllerDestinationable<DestinationType, AppContentType, TabType>
        XCTAssertEqual(secondaryDestination?.type, .colorDetail)
        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 3)

        if let lastDestination = appFlow.activeDestinations.last as? any ControllerDestinationable {
            lastDestination.moveBackInNavigationStack()
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
                
        wait(timeout: 0.7)

        // we moved back one in the navigation stack so there should only be 3 group children now
        XCTAssertEqual(navDestination.groupInternalState.childDestinations.count, 2)
        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 2)
        
        // the current child of the SplitViewDestination should now be the home Destination
        let afterBackDestination = navDestination.childDestinations().last
        
        XCTAssertEqual(afterBackDestination?.type, home?.type, "Expected currentChildDestination to be the previous Destination \(String(describing: home?.type)), but found \(String(describing: afterBackDestination?.type))")


    }

    func test_navigation_controller_removing_multiple_destinations() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .navController: NavigationControllerProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .swiftUI, .tabBar(tabs: []), .sheet, .colorNav])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        guard let navDestination = appFlow.rootDestination as? any NavigatingControllerDestinationable<DestinationType, AppContentType, TabType>, let navController = navDestination.currentController() else {
            XCTFail("Could not find Navigation Controller destination")
            return
        }

        let home = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present), assistantType: .basic))
        wait(timeout: 0.3)
        let detail = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        wait(timeout: 0.3)

        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 3)

        // simulates choosing the root from the back button menu, which UIKit performs without Destinations
        navController.popToRootViewController(animated: false)
        wait(timeout: 0.5)

        XCTAssertEqual(navDestination.childDestinations().count, 1)
        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 1)
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == home?.id || $0.id == detail?.id }), "Expected the removed Destinations to be removed from the Flow, found \(appFlow.activeDestinations.map { $0.type })")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
    }

    func test_sheet_presentation() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }
        
        let modelToPass = ColorViewModel(colorID: UUID(), color: .purple, name: "purple")
        let detailColor = ColorViewModel(colorID: UUID(), color: .red, name: "red")

        let startingType: RouteDestinationType = .colorDetail
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, contentType: .color(model: detailColor), assistantType: .basic)

        let sheetButtonInteraction = PresentationConfiguration(destinationType: .colorDetail, presentationType: .sheet(type: .present), contentType: .color(model: modelToPass), assistantType: .custom(ColorDetailActionAssistant()))

        let colorDetailProvider = ColorDetailProvider(presentationsData: [ColorDetailViewController.EventType.colorDetailButton(model: nil): sheetButtonInteraction])

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .colorDetail: colorDetailProvider
        ]
        
        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .colorNav, .swiftUI, .sheet, .start, .colorsList, .home, .tabBar(tabs: [])])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
                
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = currentDestination.currentController() as? ColorDetailViewController, currentDestination.type == startingType {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.3)
            controller.handleDetailTap()
            wait(timeout: 0.7)

            if let presentedDetailDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable {
                wait(timeout: 0.1)
                
                XCTAssert(presentedDetailDestination.type == .colorDetail, "expected current type detail, but got \(presentedDetailDestination.type) instead")
     
                if let newController = try? XCTUnwrap(presentedDetailDestination.currentController() as? ColorDetailViewController, "couldn't find colorDetail") {
                    newController.prepareForFirstAppearance()
                    wait(timeout: 0.3)
                    
                    let newState = newController.destinationState.stateModel
                    XCTAssert(newState.colorModel == modelToPass, "expected \(modelToPass), got \(String(describing: newState.colorModel))")
                    
                    // verify that the new controller is being presented in a sheet
                    XCTAssert((newController.presentingViewController != nil || newController.isBeingPresented), "Expected VC to be presented in a sheet, newController parent \(String(describing: newController.parent))")

                }
                
                
            } else {
                XCTFail("no tapped model found")
            }
        } else {
            XCTFail("expected \(startingType), found \(String(describing: appFlow.currentDestination?.type)) instead")
        }
        
    }
}

extension AppFlowTests {
    
    func moveToDetailView(startingType: RouteDestinationType, appFlow: ControllerFlow<DestinationType, TabType, ContentType>) {
        
        if let currentDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let controller = currentDestination.currentController() {
            controller.prepareForFirstAppearance()
            wait(timeout: 0.1)
            
            XCTAssert(currentDestination.type == .colorsList, "expected current type colorsList, but got \(currentDestination.type) instead")

            let pickColor = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)
            appFlow.presentDestination(configuration: pickColor)
            
            wait(timeout: 0.3)

            if let newDestination = appFlow.currentDestination as? any ControllerDestinationable & DestinationTypeable, let newController = newDestination.currentController() {
                newController.prepareForFirstAppearance()
                wait(timeout: 0.1)

                XCTAssert(newDestination.type == .colorDetail, "expected current type detail, but got \(newDestination.type) instead")
                
            } else {
                XCTFail("no tapped model found")
            }
        } else {
            XCTFail("expected colorsList, found \(String(describing: appFlow.currentDestination?.type)) instead")
        }
    }
}

/// A split view controller delegate assigned by an app, which keeps the current Destination in sync by calling the split view Destination's sync method.
final class TestSplitViewDelegate: NSObject, UISplitViewControllerDelegate {

    func splitViewController(_ svc: UISplitViewController, willShow column: UISplitViewController.Column) {
        updateCurrentDestination(in: svc)
    }

    func splitViewController(_ svc: UISplitViewController, willHide column: UISplitViewController.Column) {
        updateCurrentDestination(in: svc)
    }

    func splitViewControllerDidCollapse(_ svc: UISplitViewController) {
        updateCurrentDestination(in: svc)
    }

    private func updateCurrentDestination(in splitViewController: UISplitViewController) {
        (splitViewController as? any SplitViewControllerDestinationInterfacing)?.destination().updateCurrentDestinationForVisibleColumn()
    }
}
