## Overview

Let's take a deeper look at how Destinations can help you reduce implementation time and free up your user interfaces to focus on surprising and delighting your users.

There's a few main conceptual types in Destinations:  
**Flow:** Manages the creation, appearance, and removal of Destinations as a user navigates through the app.  
**Destination:** Represents a distinct view in the app, and coordinates routing and requests. Generally not directly used.  
**State Model:** Custom objects specific to each Destination which handle view state, business logic, and responds to events sent by the view.  
**Provider:** Builds and configures a Destination, its view, and the state model. Used by the Flow object to present new views.  
**Event:** Typically represents a user interface interaction, generally used to perform a Destination presentation or an Interactor request. Events are the foundation for decoupling the UI from the actions that the user interactions should trigger.  
**Interactor:** Represents an object that performs some work, typically by interfacing with an API, doing background processing, or some other self-contained work.  
**Action:**  A higher-level representation of an Interactor request. These can be used to build complex sequences of actions.  

## Flow

 Flows manage the creation, appearance, and removal of Destinations as a user navigates through the app. They are the single source of truth for what Destinations currently exist in the ecosystem. Typically you don't interact with them directly after they've been configured. You should almost always use either the `ViewFlow` or `ControllerFlow` classes for SwiftUI and UIKit apps respectively.

When creating a Flow object you supply it with a starting Destination, along with a list of Providers which can build all the supported Destination types. All Destination user interfaces which are presented will be attached from this starting Destination's interface. In the UI where you want to attach the Flow to (generally you want to do so at the root of your app's UI hierarchy), you can call `startingDestinationView()` on a `ViewFlow` (for SwiftUI apps) or `assignBaseController(_:)` on a `ControllerFlow` (for UIKit apps) to attach the Flow's UI hierarchy to the app's interface.

This SwiftUI app sketch shows how simple it is to add a Flow object. Just assign to the Flow object the Providers for the Destination types you want to support, as well as providing the starting Destination, and then attach the Flow's interface root to the app's UI. Please see the example projects for full implementations.
```swift
@State var appFlow: ViewFlow<DestinationType, TabType, ContentType>?
@State var hasStartedAppFlow = false

func buildAppFlow() -> ViewFlow<DestinationType, TabType, ContentType> {
        ...
        
    let startingTabs: [TabType] = [.home, .userNotes]
    let startingType: DestinationType = .tabBar(tabs: startingTabs)
    let startingDestination = DestinationPresentation<DestinationType, ContentType, TabType>(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
    
    let homeProvider = HomeProvider()
    let notesProvider = NotesProvider()
    let tabsProvider = TabsProvider()
    let providers: [DestinationType: any ViewDestinationProviding] = [
        .home: homeProvider, 
        .notes: notesProvider, 
        .tabBar(tabs: startingTabs): tabsProvider
    ]
    
    return ViewFlow<DestinationType, TabType, ContentType>(destinationProviders: providers, startingDestination: startingDestination)
}    

var body: some Scene {
    WindowGroup {
        ZStack {
            if hasStartedAppFlow {
                appFlow?.startingDestinationView()
            }
        }
        .onAppear(perform: {
            if (hasStartedAppFlow == false) {
                self.appFlow = buildAppFlow()
                self.appFlow?.start()
                hasStartedAppFlow = true
            }
        })
    }
}
        
```

## Provider

A Provider is responsible for providing a specific Destination to the Flow object when it requests one. When a Flow needs to present a new Destination it finds the Provider associated with the requested Destination type and calls the `buildDestination(...)` method on the Provider. The Provider should create the state model, the Destination object, the `View` or `UIViewController`, wire them together, create any Interactors and attach them to the Destination, and finally send the new Destination object back to the Flow.

There are two dictionaries in a Provider – `presentationsData` and `interactorsData` – which pair configuration objects with event types and are used to configure a Destination with the interface presentations and Interactor actions it supports. 

Here's a simple example that creates a ViewDestination and NotesView, assigns a state model to the view and a datasource to the Destination that will supply Note models to the UI. Note that `Destination` in this example is a typealias to NotesView.Destination which would be defined on the Provider. NotesView's `Destination` typealias actually points the definition in its `DestinationStateable` object. This object should be the source of truth for the Destination class type being used.
```swift
public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, Destination.DestinationType, Destination.ContentType, Destination.TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: DestinationPresentation<DestinationType, ContentType, TabType>, appFlow: some ViewFlowable<DestinationType, ContentType, TabType>) -> Destination? {

    let destination = Destination(destinationType: .notes, destinationConfigurations: destinationPresentations, navigationConfigurations: navigationPresentations, parentDestination: configuration.parentDestinationID)

    let state = NotesState()
    let view = NotesView(destination: destination, state: state)
    destination.assignAssociatedView(view: view)

    let datasource = NotesDatasource()
    destination.assignInteractor(datasource, to: .notes)
            
    return destination
    
}
```

## Interaction Flow

**View → User interaction → State Model → InterfaceAction → Interaction Assistant → Flow → new Destination**

One of the main responsibilities of Destinations is to handle the presentation of new views, typically triggered from a user interacting with a UI element. These Destination events are represented by `EventTypeable`-conforming enum cases which are scoped to an individual Destination.

When a user interaction triggers an event you have paired to it, the view should call `handleEvent(_:content:)` on the state model, passing in the event type and an optional content type. The state model decides what to do for each event type, but typically would end by calling back to the Destination's `performAction(for:content:)` method to trigger the configured action. For a presentation, use the non-async version of `performAction`. It can throw, and the Destination method `handleThrowable` handles that for you, logging any errors to the console with the built-in Logger class. For Interactor requests, use the async version.
```swift
// In a state model
func handleEvent(_ type: EventType, content: ContentType?) {
    switch type {
        case .viewNote:
            destination?.handleThrowable { [weak destination] in
                try destination?.performAction(for: type, content: content)
            }
    }
}
```

The `Flow` object is called by the Destination and given the action to run. When presenting a new view it will try to find an existing Destination associated with that view type, or if one is not found, builds a new one using a Destination provider assigned to its type. The Destination's interface is then presented in the view hierarchy using the presentation type assigned to the `DestinationPresentation`'s `presentationType` property.

If the event type sent to the Destination via `performAction(for:content:)` instead associated with an Interactor request, the Destination retrieves the Interactor and sends the request.

## Destination

A Destination represents a unique area in an app which can be navigated to by the user. In SwiftUI this is typically a fullscreen `View` object, and in UIKit it's a `UIViewController` class or subclass, but it can also contain a group of Destination objects such as a tab bar or a carousel. A Destination holds references to the UI element it's associated with, but it doesn't handle the particulars of laying out elements on the screen. Instead, the role of Destination objects in the ecosystem is to act as a coordinator – routing events between the UI, the state model, and the Flow, and managing the Destination's place in the navigation hierarchy.

You will almost always use the included `ViewDestination` and `ControllerDestination` classes for SwiftUI or UIKit apps respectively. And in general, once you create your Destination object in the Provider you will not need to worry about it in the app again.
 
 There is a bidirectional connection between a Destination and its interface which is handled by a `DestinationStateable`-conforming object, as well as a bidirectional connection between a Destination and the state model, as the state model needs to both send and receive requests from the Destinations ecosystem. Typically you'll create your own class that adopts this protocol so the view can observe state properties on the state model directly. When a Destination is removed from the ecosystem, cleanup of these connections is done internally to ensure no retain cycles occur.

 The state object must be stored on the user interface and should be created in the initialization method, passing in its Destination and state model.
```swift
@State var destinationState: NotesInterfaceState

init(destination: Destination, state: NotesState) {
    self.destinationState = NotesInterfaceState(destination: destination, state: state)
}
```

**Destinations comes with several default Destination classes to represent common UIKit and SwiftUI interface types:**

### UIKit

* `ControllerDestination` can be used to represent most `UIViewController`s in your UIKit apps. 
* `NavigationControllerDestination` can be used as a Destination for a `UINavigationController` class. 
* `TabBarControllerDestination` can be used as a Destination for a `UITabBarController` class. In the associated `UITabBarController` class which conforms to the `TabBarControllerDestinationInterfacing` protocol, you should implement the `customizeTabItem(for:controller:)` method. This method passes the tab's `TabType` value you supply, along with the `UIViewController` whose `tabBarItem` should be configured for that tab. On iOS 18 and later you can instead use `UITab` objects, which allow the tab bar to display as a sidebar. See [Tab bar sidebars](#tab-bar-sidebars).
* `SwiftUIContainerDestination` can be used as a Destination for a `SwiftUIContainerController`, which allows you to host SwiftUI content within UIKit via `UIHostingController` instance. The SwiftUI content is managed by a separate `ViewFlow` contained within the `SwiftUIContainerDestination`, and Destination presentation requests for new `View`s can even be sent from UIKit-based Destinations. On iOS 27.1 and later, the hosted SwiftUI content determines whether the system's vertical bar is used, so it can opt out with the `toolbarVerticalBehavior(_:)` modifier.

### SwiftUI

* `ViewDestination` can be used to represent most`View`s in your SwiftUI apps.
* `NavigationViewDestination` can be used as a Destination for a `View` which contains a `NavigationStack`. For the associated `View`, conform to the `NavigatingDestinationInterfacing` protocol. Its interface state object conforms to `NavigationDestinationStateable` and holds a `DestinationNavigator` in its `navigator` property, which handles `navigationPath` updates. You can use the included `NavigationDestinationInterfaceState` class, or your own class as shown in [State Model](#state-model). Bind the navigator's path to the `NavigationStack`, which also keeps Destinations in sync with system back navigation.

```swift
NavigationStack(path: $destinationState.navigator.navigationPath, root: {
...
})
```

* `TabViewDestination` can be used as a Destination for a `View` which contains a `TabView`.
For the associated `View`, conform to the `TabBarViewDestinationInterfacing` protocol, bind the `TabViewDestination`'s `selectedTab` property to the `TabView`'s `selection` parameter, and use its `activeTabs` property to create the tabs. This is an array of `TabModel` objects which contains a `type` property you supply and can use to configure the tabs. To display the tabs as a sidebar, see [Tab bar sidebars](#tab-bar-sidebars).

```swift
TabView(selection: $destinationState.destination.selectedTab) {
    ForEach(destinationState.destination.activeTabs, id: \.self) { tab in
        buildView(for: tab)
        .tag(tab)
        .tabItem {
            Label(tab.type.tabName, systemImage: tab.type.imageName)
        }
    }
}
```

### ViewModifiers
* `DestinationDisappearModifier` handles the removal of a Destination from the Destinations ecosystem when its associated `View` disappears from a `NavigationStack`. Apply it to every `View` pushed onto a `NavigationStack`.

```swift
// Used when building a navigation View in a ViewBuilder. Creates a DestinationDisappearModifier.
.onDestinationDisappear(destination: destinationToBuild, navigationDestination: destination())
```

* `BackNavigationModifier` adds an optional custom back button for `View`s which hold `NavigationStack`s, used in conjunction with a `NavigatingViewDestinationable`-conforming Destination and its `NavigatingDestinationInterfacing`-conforming `View`. You don't need it for standard back navigation, because Destinations tracks the system back button and gestures automatically (see [System navigation](#system-navigation)). Use it when you want a custom back button appearance or action. Note that because it hides the system back button, it also disables the system's swipe-back gestures and the back button's history menu for that `View`.

```swift
// Used when building a navigation View in a ViewBuilder. Creates a BackNavigationModifier.
.goBackButton {
	// this is a NavigatingDestinationInterfacing method which requests the navigator to move to the previous Destination in the path.
	backToPreviousDestination(currentDestination: destinationToBuild)
}
```

* `SheetPresenter` manages the presentation of SwiftUI sheets. Used in conjunction with `SheetPresentation`, this `ViewModifier` automatically enables the presentations of Destinations in sheets which are presented from the Destination this modifier is applied to. Views which support sheet presentations should implement the `SheetPresenting` protocol on their state model. See the basic SwiftUI example project for an example of sheet support.

```swift
// Used on the View's body. Creates a SheetPresenter ViewModifier.
.destinationSheet(presentation: stateModel.sheetPresentation)
```

### Sheet sizing

Sheets can size themselves to fit their content, follow their content's height as it changes, and still be expanded to other detents.

**SwiftUI**

Include the `.fitsContent` detent in the `presentationDetents` of a `ViewSheetPresentationOptions` model. Use `contentAlignment` to position the content when the sheet is larger than it, such as when it's expanded to `.large`.

```swift
var options = ViewSheetPresentationOptions(presentationDetents: [.fitsContent, .large], contentAlignment: .top)
let presentation = DestinationPresentation<DestinationType, ContentType, TabType>(
    destinationType: .details,
    presentationType: .sheet(type: .present, options: SheetPresentationOptions(swiftUI: options)),
    assistantType: .basic)
```

Some container Views like `NavigationStack`, `List`, `Form`, and `TabView` don't report a natural height, so a sheet containing one falls back to a `.medium` detent unless the View is given a height. See the `.fitsContent` documentation for how to measure a `NavigationStack`'s content.

To track and change the sheet's selected detent, provide an `initialDetent`, which must be one of the `presentationDetents`. The presenting state model can read and set `sheetPresentation.selectedDetent`, and Views inside the sheet can use the `destinationSheetSelectedDetent` environment value.

```swift
// In the sheet's View
@Environment(\.destinationSheetSelectedDetent) private var selectedDetent

Button("Expand") {
    selectedDetent?.wrappedValue = .large
}
```

When the sheet's own state model should choose the detent, for example based on the result of a network request, give the state model a property for the detent it wants and sync it with the environment value in both directions:

```swift
.onChange(of: stateModel.preferredDetent) { _, detent in
    selectedDetent?.wrappedValue = detent
}
.onChange(of: selectedDetent?.wrappedValue, initial: true) { _, detent in
    stateModel.preferredDetent = detent
}
```

On iOS 18 and later, you can also set a sheet's `PresentationSizing`, such as `.page`, `.form`, or `.fitted`, with the `presentationSizing` parameter of the `ViewSheetPresentationOptions` initializer. Sizings modified with `fitted(horizontal:vertical:)` or `sticky(horizontal:vertical:)`, and custom sizings, are also supported. Presentation sizing affects sheets in regular size classes, such as on iPad. It can be combined with detents, for example `.fitted` sizing with a `.fitsContent` detent sizes an iPad sheet to its content's width and height.

```swift
if #available(iOS 18.0, *) {
    options = ViewSheetPresentationOptions(presentationDetents: [.fitsContent, .large], presentationSizing: .fitted)
}
```

On iOS 27 and later, you can also set where a sheet is placed within the presenting view with the `presentationPlacement` parameter, using a `PresentationPlacement` such as `.leading`, `.center`, or `.trailing`. It can be used on its own or together with `presentationSizing`. Like presentation sizing, placement affects sheets in regular size classes, such as on iPad.

```swift
if #available(iOS 27.0, *) {
    options = ViewSheetPresentationOptions(presentationDetents: [.fitsContent, .large], presentationSizing: .fitted, presentationPlacement: .trailing)
}
```

**UIKit**

Create a `fitsContent(in:)` detent in the `configurationClosure` of a `ControllerSheetPresentationOptions` model. UIKit sheets require their detents to be ordered from smallest to largest.

```swift
let options = ControllerSheetPresentationOptions(configurationClosure: { sheet in
    sheet.detents = [.fitsContent(in: sheet), .large()]
})
```

The sheet's height comes from its view controller's `preferredContentSize` or from its Auto Layout constraints. Destinations handles SwiftUI content presented in a `SwiftUIContainerController` as well, resizing the UIKit sheet automatically when its size changes. For other specialized content that does not report a natural height, call `invalidateFitsContentDetent()` on the content's Destination after its height changes:

```swift
destination().invalidateFitsContentDetent()
```

### Popovers

In UIKit, a Destination can be presented in a popover by setting the `presentationStyle` of a `ControllerSheetPresentationOptions` model to `.popover`. The popover's anchor should be set in the model's `popoverConfigurationClosure`, along with the popover presentation controller's `sourceView`, `sourceItem`, or `barButtonItem` properties. The closure also receives the presenting controller, which you can use to find the anchor view.

```swift
let options = ControllerSheetPresentationOptions(presentationStyle: .popover, popoverConfigurationClosure: { popover, presentingController in
    popover.sourceItem = presentingController.navigationItem.rightBarButtonItem
})
let presentation = DestinationPresentation<DestinationType, ContentType, TabType>(
    destinationType: .colorPicker,
    presentationType: .sheet(type: .present, options: SheetPresentationOptions(uiKit: options)),
    assistantType: .basic)
```

* If no anchor is set, Destinations centers the popover over the presenting controller's view without an arrow and logs a warning, rather than letting UIKit throw an exception.
* If the closure doesn't set the popover's `backgroundColor`, Destinations sets it to that of the presented controller's view so that the popover's arrow matches its content.
* As with sheets, Destinations removes a popover's Destination from the Flow when the user dismisses it, including when it has adapted to a sheet that the user swipes away. If you assign your own delegate to the popover presentation controller in the closure, call `performSystemNavigationAction(navigationType: .dismissSheet, options:)` on the popover's Destination when the user dismisses it.

### System navigation

When a user initiates a system navigation action, such as the system back button, back swipe gesture, or a sheet dismissal, Destinations handles these automatically, keeping its state in sync with the UI stack without any extra code in your app.

**SwiftUI**
* When a `NavigationStack` pops Views on its own, whether from the system back button, the edge swipe and content swipe gestures, or the back button's history menu, Destinations removes the popped Destinations from the Flow and updates the current Destination, using the same process as `moveBackInNavigationStack()`. This works as long as the `NavigationStack`'s path is bound to the navigator, as in `NavigationStack(path: $destinationState.navigator.navigationPath)`.
* Sheets the user dismisses, such as with a swipe or tapping the background, are handled by `SheetPresenter`.

**UIKit**
* For `UINavigationController`s managed by a `NavigationControllerDestination`, Destinations stays in sync with pops from the system back button, the edge swipe and content swipe gestures, and the back button's history menu, including pops of several screens at once. Destinations updates its state when the pop transition finishes. An edge swipe the user cancels leaves its state unchanged. Note that Destinations acts as the delegate for these navigation controllers, so their `delegate` should not be reassigned if you wish the controller to participate as a navigation stack in the Destinations ecosystem.
* Sheets presented by Destinations are removed from the Flow when the user dismisses them with a system navigation action, such as with a swipe, so you don't have to do anything to handle them. Destinations does respect your own delegate implementation to the sheet's presentation controller (i.e. a `ControllerSheetPresentationOptions` configuration closure). If you implement your own delegate, you should call `performSystemNavigationAction(navigationType: .dismissSheet, options:)` on the sheet's Destination when the user dismisses the sheet.
* To dismiss a sheet from a button inside the sheet, simply call `dismissSheet()` on a Destination within the sheet's view hierarchy. You can also use a `.sheet(type: .dismiss)` presentation. However, avoid calling `dismiss(animated:)` on the sheet's controller directly, as UIKit doesn't report programmatic dismissals to the sheet's presentation controller delegate and Destinations wouldn't get the update.

```swift
// A close button in the sheet
destination().dismissSheet()
```

### Split View collapsing

A split view collapses into a single column in compact widths, such as on iPhone or on the outer display of iPhone Duo. When a Destination is presented in a column of a collapsed split view, Destinations shows that column so the presented Destination is visible.

**SwiftUI**
* When setting up the `NavigationSplitView`, pass the split view Destination's `preferredCompactColumn` binding to the `preferredCompactColumn` parameter. Its value is updated when a Destination is presented in a column. To change it programmatically, call `updatePreferredCompactColumn(column:)` on the Destination.
* Pass the split view Destination's `columnVisibility` binding to your `NavigationSplitView`'s `columnVisibility` parameter. It is updated when the user shows or hides columns, and its initial value can be set with the `columnVisibility` parameter of `NavigationSplitViewDestination`'s initializer. To change it yourself, call `updateColumnVisibility(visibility:)` on the Destination.
* The default column shown when the split view first collapses is the sidebar. This can be changed with the `preferredCompactColumn` parameter of `NavigationSplitViewDestination`'s initializer.
* Destinations stays in sync when the user navigates back between the columns of a collapsed split view, including columns which contain a `NavigationStack`. To do this, each column's content must be displayed with a `BindableContainerView`, as in the example below.
* Destinations keeps `NavigationSplitView`'s default behavior when the split view collapses, such as when iPhone Duo closes: the split view keeps showing the column the user was viewing. If your app needs different behavior, such as always showing the detail column in compact widths, call `updatePreferredCompactColumn(column:)` on the split view Destination with the column to show. For example, call it when the `horizontalSizeClass` environment value changes to `.compact`.

```swift
NavigationSplitView(columnVisibility: destinationState.destination.columnVisibility, preferredCompactColumn: destinationState.destination.preferredCompactColumn) {
    BindableContainerView(content: $destinationState.destination.currentSidebar)
} detail: {
    BindableContainerView(content: $destinationState.destination.currentDetail)
}
```

**UIKit**
* No changes to your app are needed. When a `UISplitViewController` is collapsed, Destinations calls its `show(_:)` method with the column a Destination is presented in.
* Destinations stays in sync when the user navigates between the columns of a collapsed split view, such as going back to the primary column with the system back button. To do this, `ControllerFlow` becomes the `UISplitViewController`'s delegate when the split view Destination is presented, unless your app has already assigned one. If your app uses its own delegate, call `updateCurrentDestinationForVisibleColumn()` on the split view Destination from the delegate's `splitViewController(_:willShow:)`, `splitViewController(_:willHide:)`, and `splitViewControllerDidCollapse(_:)` methods to keep Destinations in sync.

```swift
func splitViewController(_ svc: UISplitViewController, willHide column: UISplitViewController.Column) {
    (svc as? any SplitViewControllerDestinationInterfacing)?.destination().updateCurrentDestinationForVisibleColumn()
}
```

* Destinations keeps `UISplitViewController`'s default behavior when it collapses. To choose which column is shown, implement `splitViewController(_:topColumnForCollapsingToProposedTopColumn:)` in your split view controller's delegate.

### Tab bar sidebars

On iOS 18 and later, tab bars can display their tabs as a sidebar, such as on iPad or on the inner display of iPhone Duo. Destinations keeps the selected tab in sync whether the user selects a tab in the tab bar or the sidebar.

**SwiftUI**

Build the tabs with `Tab(_:systemImage:value:)`, passing each `TabModel` from the `TabViewDestination`'s `activeTabs` as the tab's value, and apply the `.sidebarAdaptable` tab view style. On iPhone the tab bar is shown by default, so on iOS 27 and later also apply `defaultTabBarPlacement(.sidebar)`, which lets the sidebar display when there's room for it, such as on the inner display of iPhone Duo. Because `Tab` requires iOS 18 and `defaultTabBarPlacement(_:)` requires iOS 27, an app supporting earlier versions should check availability, as in this example. The `#if compiler(>=6.4)` check lets the app keep building with Xcode versions earlier than 27.

```swift
// requires iOS 18
TabView(selection: $destinationState.destination.selectedTab) {
    ForEach(destinationState.destination.activeTabs, id: \.self) { tab in
        Tab(tab.type.tabName, systemImage: tab.type.imageName, value: tab) {
            buildView(for: tab)
        }
    }
}
.tabViewStyle(.sidebarAdaptable)
.modifier(SidebarTabBarPlacementModifier())

struct SidebarTabBarPlacementModifier: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) {
            content.defaultTabBarPlacement(.sidebar)
        } else {
            content
        }
        #else
        content
        #endif
    }
}
```

If your app needs to support iOS 17, keep using `TabView` built with `tabItem(_:)`, and tag each tab with its `TabModel` so that it matches the `selectedTab` binding.

**UIKit**

On iOS 18 and later, a `UITabBarController` can display its tabs as a sidebar, such as on iPad or on the inner display of iPhone Duo. This requires tabs to be `UITab` objects rather than view controllers with tab bar items. To use them, implement `customizeTab(for:controller:)` in your `TabBarControllerDestinationInterfacing` controller and return a `UITab` for each tab. Its `viewControllerProvider` must return the supplied controller, and each tab's `identifier` must be unique. To show the sidebar, set the controller's `mode` to `.tabSidebar`. On iPhone the tab bar is shown by default, so on iOS 27 and later also set `sidebar.preferredPlacement` to `.sidebar`, which lets the sidebar display when there's room for it, such as on the inner display of iPhone Duo.

```swift
init(destination: Destination) {
    self.destinationState = DestinationInterfaceState(destination: destination)
    super.init(nibName: nil, bundle: nil)

    if #available(iOS 18.0, *) {
        mode = .tabSidebar
    }
    #if compiler(>=6.4)
    if #available(iOS 27.0, *) {
        sidebar.preferredPlacement = .sidebar
    }
    #endif
}

@available(iOS 18.0, *)
func customizeTab(for tab: AppTabType, controller: UIViewController) -> UITab? {
    return UITab(title: tab.tabName, image: UIImage(systemName: tab.imageName), identifier: tab.rawValue) { _ in controller }
}
```

* When `customizeTab(for:controller:)` returns `UITab` objects, `customizeTabItem(for:controller:)` isn't called. Set each tab's title, image, and badge on its `UITab`, because changes to a controller's `tabBarItem` aren't shown. Keep implementing `customizeTabItem(for:controller:)` if your app needs to support iOS 17, where `UITab` isn't available.
* The default implementation of `customizeTab(for:controller:)` returns `nil`, which keeps the tabs based on view controllers.

## State Model

A state model is a MainActor object that conforms to the `StateModeling` protocol and houses the business logic and view state for a Destination. It is the central interface of the user interface to the Destinations framework via its `handleEvent(_:content:)` method.  Where a Destination acts as a coordinator – routing events and managing presentation – the state model owns the data of the user interface, the business logic, and the requests and responses of Interactors. This separation keeps the Destination free of feature-specific logic, allows the state model to be swapped out for testing mocks or A/B variants, and gives the view a single observable object to bind properties to.

For views that have no state or custom events, you can simply use the included `DefaultDestinationState` along with its wrapper object `DestinationInterfaceState`. However in most cases you will want to create your own custom state models. The state model holds the business logic and view state for the Destination, and is where you should implement lifecycle methods like `prepareForPresentation`, `prepareForAppearance(isVisible: Bool)`, and `prepareForDisappearance(wasVisible: Bool)`. **Note:** For SwiftUI these lifecycle hooks are a much more reliable way to setup and tear down state than relying on SwiftUI's `.onAppear` modifier.

A state model is held within the user interface's `DestinationStateable` object and is associated with a single Destination type through its `Destination` associated type, which determines its `EventType`, `InteractorType`, and `ContentType`. A typical state model looks like this:

```swift
@Observable
final class NotesState: StateModeling {

    typealias Destination = NotesView.Destination
    typealias EventType = NotesView.EventType
    typealias InteractorType = Destination.InteractorType
    typealias ContentType = Destination.ContentType

    var destination: Destination?

    var items: [Note] = []
    var selectedItem: Note.ID?

    init(destination: Destination? = nil) {
       self.destination = destination
    }

    func handleEvent(_ type: EventType, content: ContentType?) {

        switch type {
            case .nextButtonTapped:
                Task { [weak destination] in
                    // the content is a case of the Destination's ContentType, which the Interactor's assistant turns into a request
                    let result = await destination?.performAction(for: type, content: .noteRequest(id: 12345))
                    
                    switch result {
                        case .success(let response):
                            ...
                        case .failure(let error):
                            ...
                        case .none:
                            // the Destination was removed before the request completed
                            break
                    }
                }
        }
    }

}
```

The main way to interact with the state model from your user interface is via the `handleEvent(_:content:)` method. Typically your custom state model should switch on the event type received and either handle it internally or call back to the Destination to trigger the presentation or action(s) associated with the event type. Use the throwing `performAction(for:content:)` for presentations, and the async/await `performAction(for:content:)` or `performActions(for:content:)` methods for Interactor requests and action sequences. You can even create a custom action sequence at runtime and pass it to `performActions(configuration:content:)`.

Most of the lifecycle and event handling methods on `Destinationable` have matching methods on `StateModeling` which you can implement in your custom state. When the Destination receives one of these calls its default implementation forwards the call on to the state model. You can implement any of the following on your state class as needed:

* `handleInteractorResult(result:for:)` and `handleAsyncInteractorResult(result:for:)` – Called when an Interactor returns a response to a request made from a call to a Destination's `performAction(for:content:)` method. If the request was successful, you can cast the `ResultData` of the content model to the ContentType you are expecting and update the state accordingly. Generally, use of this method is discouraged in favor of the more modern async/await calls that return a Result directly.
* `prepareForPresentation()` – Called once when the Destination is first presented by a Flow, before its UI is built. Use this for initial state setup that should only run once.
* `prepareForAppearance(isVisible: Bool)` – Called each time the Destination's UI is about to become active. The `isVisible` parameter indicates whether this Destination will actually be on-screen, which is useful for skipping setup work in the middle of a deep-link path presentation.
* `prepareForDisappearance(wasVisible: Bool)` – Called each time the Destination's UI is about to become inactive. Use this for teardown tasks.
* `configureInteractor(_:type:)` – Called automatically when an Interactor is assigned to the Destination. This is a good place to make any initial requests needed to setup the Interactor.
* `cleanupResources()` – Called when the Destination is about to be removed from the Flow. Use this to stop in-progress Interactor tasks and release resources.

The state model should be created by the Destination's Provider when its `buildDestination` method is called by the Flow. The View holds the state model in a `DestinationStateable`-conforming object, or a `NavigationDestinationStateable`-conforming object when the View contains a `NavigationStack`. Destinations provides a generic `DestinationInterfaceState` class if your user interface needs no specific state model, however in general you will want to have a custom object for each interface in your app. This interface object is also a good place to put your `EventTypeable` and `InteractorTypeable` enum types to define the events and interactors associated with the Destination.
```swift
@Observable
final class NotesInterfaceState: NavigationDestinationStateable {

    @AutoCaseIterable
    enum Events: EventTypeable {
        ...
    }

    enum InteractorType: InteractorTypeable {
        case notes
    }

    typealias Destination = NavigationViewDestination<Events, NotesView, Routes, AppContentType, AppTabType, InteractorType>

    var destination: Destination
    var navigator: any DestinationPathNavigating = DestinationNavigator()
    var stateModel: NotesState

    init(destination: Destination, state: NotesState) {
        self.destination = destination
        self.stateModel = state
        navigator.navigatorDestinationID = destination.id
    }
}
```

The user interface can access the state model through this interface state object, observing properties for updates:
```swift
struct NotesView: NavigatingDestinationInterfacing {
    <....>
    @State var destinationState: NotesInterfaceState
    
    init(destination: Destination, state: NotesState) {
        self.destinationState = NotesInterfaceState(destination: destination, state: state)
    }
    
    var body: some View {
        NavigationStack(path: $destinationState.navigator.navigationPath, root: {
            List(stateModel.items, selection: $destinationState.stateModel.selectedItem) { note in
                NotesRow(item: note)
            }
        })
        <....>
    }
}
```


### Configure a Destination

To really make a Destination a first-party member of the ecosystem we need to define interface presentation and Interactor request actions on it. Once we assign these to an event type and give them to a Provider, the state model (via a user interaction or business logic) can trigger one of these actions simply by passing along the event type.

#### Interface Presentations

`DestinationPresentation` objects should be created to define every Destination presentation a user can initiate. These presentation objects can be reused in multiple destinations (such as presenting an error sheet or account screen), or attached to a specific Destination. There's a few main properties to configure. 

* The `destinationType` property represents the type of Destination to be presented. This should be a value of an enum type of your choosing. Multiple presentations may use the same type. For instance, you could have a `.userProfile` type that is represented in two different `DestinationPresentation`s – presented in your app both in a Profile tab and also appearing in a sheet. This property is optional, but if you intend to display a new Destination then you'll need to define one.
* The `presentationType` property denotes how a Destination's interface should be presented in the UI, such as in a navigation stack or a sheet. Several types are available that represent system navigation type as well as custom behaviors. Each of the built-in presentation types is described below.
* The `contentType` property allows you to pass in a content model to supply configuration data or initial data for the Destination's interface.
* The `assistantType` property allows you to define an assistant which provides additional configuration when the Destination is being presented. In the majority of cases you can just use the `.basic` assistant which Destinations implements internally.

Destinations has several built-in presentation types which `DestinationPresentation` supports to enable native SwiftUI and UIKit UI navigation, as well as more complex or custom behavior.

* **`navigationStack(type: NavigationPresentationType)`** This presentation type will add and present a Destination in a navigation stack such as SwiftUI's `NavigationStack` or UIKit's `UINavigationController`.
* **`tabBar(tab: TabType)`** This presentation type will present a Destination in the specified tab of a tab bar component, such as SwiftUI's `TabView` or UIKit's `UITabBarController`. If no `destinationType` is present in the `DestinationPresentation` model, the specified tab will simply be selected, becoming the active tab within the interface.
* **`splitView(column: SplitViewColumn)`** This presentation type will present a Destination in a column of a split view interface, such as a `UISplitViewController` or SwiftUI's `NavigationSplitView`. The `column` parameter defines the column of the split view to present the Destination in. See [Split View collapsing](#split-view-collapsing) for information on showing the column when the split view is collapsed.
* **`addToCurrent`** This presentation type adds a Destination as a child of the currently-presented Destination. Note that this type only works with UIKit and utilizes `UIViewController`'s `addChild` method.
* **`replaceCurrent`** This presentation type replaces the currently-presented Destination with a new Destination in system UI components which allow that.
* **`replaceRoot`** This presentation type removes all active Destinations in the Flow and sets a new root Destination. This is useful in use cases such as a user signing out, where you need to remove all the current UI and present a new screen.
* **`moveToNearest`** This presentation type finds the nearest Destination of the specified type in the view hierarchy and makes it the current Destination, starting from the current Destination and moving upwards in the hierarchy. Typically this presentation type would be used to move to another Destination's user interface higher in a navigation stack. The target Destination type is specified via the `destinationType` property of the associated ``DestinationPresentation`` model and is required.
* **`sheet(type: SheetPresentationType, options: SheetPresentationOptions?)`** This presentation type presents (or dismisses) a Destination in a sheet. The `options` parameter allows you to customize how the sheet is presented, configuring SwiftUI-specific options with a `ViewSheetPresentationOptions` model and UIKit-specific options with a `ControllerSheetPresentationOptions` model. For UIKit, the `configurationClosure` is only called for presentation styles that use one, such as `.pageSheet` and `.formSheet`. See [Sheet sizing](#sheet-sizing) for information on sizing sheets to fit their content.
* **`destinationPath(path: [DestinationPresentation])`** This presentation type presents a path of multiple Destination objects, useful for providing deep linking functionality or building complex state with one user interaction. Note that the `destinationPath` presentation type will automatically disable the navigation stack presentation animations of all of its Destination presentations to better support deep linking use cases. This default behavior can be overriden by adding a `NavigationStackPresentationOptions` model with its `shouldAnimate` property set to true for each `DestinationPresentation` you want to change.
* **`custom(presentation: CustomPresentation<DestinationPresentation>)`** This presentation type enables you to present a custom presentation of a Destination. It can be used to support the presentation of custom UI, as well as system components which Destinations does not directly support. The `presentation` parameter allows you to use a `CustomPresentation` model with specialized closures to provide whatever functionality you need.

#### Interactor requests

For Interactor requests, use `InteractorConfiguration` objects to define actions which can be requested from UI interactions.
* The `interactorType` property defines the type of Interactor to request an action from. The association between a specific Interactor and an interactor type is made when calling the `assignInteractor(_:to:)` method on a Destination.
* The `actionType` property defines the specific action of the interactor to be requested, represented by an enum type of your choosing and is scoped to individual Interactors.
* The `assistantType` property allows you to define an assistant which handles requests and responses to its Interactor.

You can also supply more complex action sequences with `ActionSequenceConfiguration` or `ActionGroupConfiguration`. They both conform to `InteractorConfiguring` as `InteractorConfiguration` does so they can be assigned to an Event in the same way.

These `DestinationPresentation`s and `InteractorConfiguration` objects are assigned to a specific Event type in the `presentationsData` and `interactorsData` dictionaries respectively.
```swift
struct NotesListProvider: ViewDestinationProviding {

    typealias Destination = NotesView.Destination
    typealias TabType = Destination.TabType
    typealias ContentType = Destination.ContentType

    var presentationsData: [Destination.EventType: DestinationPresentation<DestinationType, AppContentType, TabType>] = [:]
    var interactorsData: [Destination.EventType : any InteractorConfiguring<Destination.InteractorType>] = [:]

    init() {

        // presentations
        let noteSelection = DestinationPresentation<DestinationType, ContentType, TabType>(
                destinationType: .noteDetail, 
               presentationType: .navigationStack(type: .present), 
                  assistantType: .basic)

        presentationsData = [.noteButton: noteSelection]

        // interactor requests
        let listAction = InteractorConfiguration<Destination.InteractorType, NotesDatasource>(
                interactorType: .notes, 
                    actionType: .list, 
                 assistantType: .custom(NotesAssistant()))

        let addNoteAction = InteractorConfiguration<Destination.InteractorType, NotesDatasource>(
                interactorType: .notes, 
                    actionType: .addNote, 
                 assistantType: .custom(NotesAssistant()))

        interactorsData = [.initialRetrieval: listAction, .tapNewNoteButton: addNoteAction]

    }

    <.....>
}
```

## Interactor

 The concept of Interactors comes from [Clean Swift](https://clean-swift.com), used in its architecture as a way to move logic and datasource management out of view controllers. In Destinations, the `Interactable` and `AsyncInteractable` protocols represents Interactor objects which provide an interface to perform some task or data request, typically by interfacing with an backend API, interfacing with system frameworks, or some other self-contained work.
 
Though requests to Interactors can be made using a Destination's `performRequest` method, in general one should use the Destination's `performAction(for:content:)` method. This abstracts the specific implementation details of an interactor away from the interface and lets it focus on making requests through a standardized request. The recommended way is to assign an event type to your request and using an `InteractorAssisting`-conforming assistant to configure the request, leaving the Destination's interface free of associated business logic.

 Interactors should be created by Providers and attached to the Destination when created with an associated interactor enum type. Like with interface presentation actions, Interactor requests are associated with a particular `InterfaceAction` object and are represented by an `InteractorConfiguration` model object, which is all stored in the Destination. Action types for each Interactor are defined as enums, keeping Interactor-specific knowledge out of the interface. 

For example, here we're creating an Interactor action for making a pagination request to the NotesDatasource and associating the action to a `moreButton` event type.
```swift
let paginateAction = InteractorConfiguration<NotesProvider.InteractorType, NotesDatasource>(
                    interactorType: .notes, 
                    actionType: .paginate, 
                    assistantType: .custom(NotesAssistant()))
let notesProvider = NotesProvider(interactorsData: [.moreButton: paginateAction])
```
 As with interface presentation events, Interactor requests are typically made by having the state model call the `performAction(for:content:)` method on the Destination and sending the event type associated with the interactor request.

### Transformers

Destinations has a concept of Transformers. These are simple objects which conform to `ContentTransformable`, and their job is to take one content type and transform it into another one. For instance, you could supply an output transformer that takes the raw response model of an Interactor's API request action and transforms it into a view model used to display within your app. Though transformers are used for different use cases within Destinations, the fact that they all conform to the same protocol means they can be reused across your app.

#### Use cases
| Use | Where to set it | Conversion type |
|---|---|---|
| Handling transformations to and from an Interactor internal types | the `transformer(request:result:)` assistant type of an `InteractorConfiguration` | `ContentType` to the Request's types, and back |
| Handling transformations to and from a Sequence step's Interactor types | the `transformer(request:result:)` assistant type of an `ActionConfiguration` | `ContentType` to the Request's types, and back |
| Transforming the result of a custom assistant's Interactor | the custom assistant's `resultTransformer` property | `Request.ResultData` to `ContentType` |
| Overriding a custom assistant's result transformation in a sequence step | the `resultTransformer` parameter of an `ActionConfiguration` | `Request.ResultData` to `ContentType` |
| Transforming content types between sequence steps | the `inputTransformer` parameter of `.step(_:inputTransformer:)` | `ContentType` to `ContentType` |
| Transforming the content type of a branch path's output | the `transformer` parameter of `.branch(when:action:transformer:)` and `.otherwise(_:transformer:)` | `ContentType` to `ContentType` |

To transform content types with the built-in assistants, use the `.transformer(request:result:)` assistant type, for both Interactor events and action sequence steps. A custom assistant can have its own result transformer assigned to it with the `resultTransformer` property, which works for both Interactor events and sequence steps. An `ActionConfiguration`'s `resultTransformer` parameter is only necessary when a sequence step that uses a custom assistant needs a different type conversion than the assistant's own, as described in [Converting a custom assistant's results](#converting-a-custom-assistants-results). Handling transformations of content types is covered in the [Action Sequences guide](ActionSequenceGuide.md#passing-results-between-steps).

### Interactor assistants

Interactor assistants are conduits between a Destination and its Interactors, mainly used in conjunction with the `performAction(for:content:)` method. They create the actual Request model to be passed to the Interactor based on the interface action type passed to it, and for async assistants they also pass on the result of the Interactor's operation to the Destination. They are defined when creating an `InteractorConfiguration` and there are four types: `basic`, `basicAsync`, `transformer(request:result:)`, and `custom(_:)`. The `basic` and `basicAsync` types represent built-in assistants to be used with synchronous and async Interactors respectively.  If the content state passed in with a request is the same type as the Request's `ResultData` type, these assistant types are all you need. If you need to pass in content with the request, this type can also handle that automatically if the content's type is the same as the Request's `RequestContentType`. Otherwise, you will need to use a `transformer` assistant type which converts request and result content types using the given transformers when the Interactor's `Request.RequestContentType`/`Request.ResultData` differ from the Destination's `ContentType`. Only in cases where you need to supply custom logic or dynamic content state handling would you need to use the `custom` type with a custom assistant.

#### Transforming content types with `transformer`

If an async Interactor's `Request.RequestContentType` or `Request.ResultData` differ from the Destination's `ContentType`, you can use the `transformer(request:result:)` assistant type and supply request and result transformers to do the conversion for you. You can use the same assistant type with the same transformers on an action sequence step's `ActionConfiguration`.

* `request` converts the Destination's `ContentType` into the Request's `RequestContentType` before a request is made. Pass `nil` if the Interactor doesn't need any content passed in, or if the two types are already the same.
* `result` converts the Interactor's `Request.ResultData` into the Destination's `ContentType` after the request completes. Pass `nil` if the two types are already the same.

Passing `nil` for both is valid, but is equivalent to just using `basicAsync`.

```swift
struct ColorsRequestTransformer: ContentTransformable {
    func transform(input: AppContentType) throws -> ColorsRequestContent {
        if case .colorsRequest(requestModel: let model) = input {
            return model
        }
        return .numColorsToRetrieve(3)
    }
}

struct ColorsResultTransformer: ContentTransformable {
    func transform(input: ColorsResult) throws -> AppContentType {
        switch input {
            case .retrievedColors(let models):
                return .colors(models: models)
        }
    }
}
```

#### Custom assistants

A custom async assistant implements the `asyncRequest(destination:actionType:content:)` method and returns the Interactor's Result directly. It should create a Request object with the provided action type and any other configuration state, call `performRequest(interactor:request:)` on the Destination, and return the result. Destinations sends that result back to the state model as the return value of the async `performAction(for:content:)`, and action sequence steps reach the same method through `asyncRequestForAction(destination:actionType:content:resultTransformer:)`, so one implementation serves both. If the Interactor's `ResultData` is the Destination's `ContentType`, that's all you need. Otherwise, convert the result as described in [Converting a custom assistant's results](#converting-a-custom-assistants-results).

Here's an example custom assistant where we're requesting the Interactor to add a Note. The Note model is passed via the `content` parameter and then added to the action type, which the assistant passes in with the NoteRequest to the Interactor before returning its result.
```swift
struct AddNoteAssistant: AsyncInteractorAssisting {
    typealias InteractorType = NotesView.InteractorType
    typealias Request = NoteRequest
    typealias ContentType = AppContentType

    let interactorType: InteractorType = .notes
    let requestMethod: InteractorRequestMethod = .async

    func asyncRequest<Destination: InteractorResultHandling>(destination: Destination, actionType: Request.ActionType, content: ContentType?) async -> Result<Request.ResultData, Error> where Destination.InteractorType == InteractorType {
        switch actionType {
            case .add:
                guard case .note(model: let note) = content else {
                    return .failure(DestinationsError.incompatibleType(message: "Adding a note requires a note model."))
                }
                let request = NoteRequest(action: .add(note: note))
                return await destination.performRequest(interactor: interactorType, request: request)
        }
    }
}
```

You might also want to use a custom assistant to handle an Interactor which returns an ongoing sequence of values, for instance listening to Core Location updates or consuming updates from a real-time server subscription. Because those produce more than one result, such an assistant implements `handleAsyncRequest(destination:actionType:content:)` instead and sends each value to the state model with the Destination's `handleAsyncInteractorResult(result:for:)` method. You can see an example of this with the Counter tab in the SwiftUI basic example project, which consumes values from an AsyncStream.

#### Converting a custom assistant's results

Async results reach the Destination through the assistant's `resolveAsyncRequest(destination:actionType:content:resultTransformer:)` method. The async `performAction(for:content:)` method calls it directly, and action sequence steps call it through `asyncRequestForAction(destination:actionType:content:resultTransformer:)`. Its default implementation calls your `asyncRequest(destination:actionType:content:)` and converts the Interactor's `ResultData` to the Destination's `ContentType`, using the `resultTransformer` passed in by the caller if there is one, or else the assistant's own `resultTransformer` property, or else just does a direct cast.

When a custom assistant's Interactor returns a `ResultData` type that isn't the Destination's `ContentType`, give the assistant a `resultTransformer` property that transforms the result type. An action sequence step that uses the custom assistant can also supply its own result transformer with its `ActionConfiguration`'s `resultTransformer` parameter, which takes precedence over the assistant's `resultTransformer` property.
```swift
struct NotesListResultTransformer: ContentTransformable {
    func transform(input: NotesListResult) throws -> AppContentType {
        switch input {
            case .notes(let notes):
                return .notes(models: notes)
        }
    }
}

struct NotesListAssistant: AsyncInteractorAssisting {
    typealias InteractorType = NotesView.InteractorType
    typealias Request = NotesListRequest // its ResultData is NotesListResult
    typealias ContentType = AppContentType

    let interactorType: InteractorType = .notes
    let resultTransformer: (any ContentTransformable<NotesListResult, AppContentType>)? = NotesListResultTransformer()

    func asyncRequest<Destination: InteractorResultHandling>(destination: Destination, actionType: Request.ActionType, content: ContentType?) async -> Result<Request.ResultData, Error> where Destination.InteractorType == InteractorType {
        return await destination.performRequest(interactor: interactorType, request: NotesListRequest(action: actionType))
    }
}
```

If a custom assistant needs custom logic to transform its results, it can override `resolveAsyncRequest(...)` instead. In that case, apply any `resultTransformer` that's passed in first, using its `transform(result:)` method, so that a sequence step's result transformer still takes precedence.

### Handling an Interactor result

We've shown how to connect an Interactor action to an event request, but how do we handle the result of the operation?  

When using an Interactor that conforms to `AsyncInteractable` and making a request via the Destination's async `performAction(for:content:)` method, the Result is passed back directly via an await. Its success value is the Destination's `ContentType`, already converted from the Interactor's `ResultData` by the assistant. For non-async Interactors you can use the non-async version of `performAction(for:content:)` and receive the result via the state model's `handleInteractorResult(result:for:)` method, and from there cast the response's `ResultData`.
```swift
// In a state model
Task {
    let result = await destination?.performAction(for: .retrieveNotes, content: content)
    
    switch result {
        case .success(.notes(models: let notes)):
            self.items = notes
        case .success:
            break
        case .failure(let error):
            destination?.logError(error: error)
        case .none:
            // the Destination was removed before the request completed
            break
    }
}
```

If you wish to forego passing off requests to the Destination (thus bypassing the assistant as well) and instead deal directly with an Interactor, such as using a TaskGroup to make multiple requests, you can access the Interactor from the Destination. Making requests of the interactor this way allows you to directly access the request's `ResultData` type in the response, but at the cost of a loss of abstraction of implementation details. It's not recommended, but it's available for advanced use cases.
```swift
guard let interactor = destination?.interactor(for: .notes) as? any AsyncInteractable<NotesRequest> else { return }
Task {
    let result = await interactor.perform(request: NotesRequest(action: .retrieve))
    switch result {
        case .success(let response):
            ...
        case .failure(let error):
            destination?.logError(error: error)
    }
}
```

## Action Sequences

For workflows that involve more than one Interactor request, Destinations provides Action Sequences. They're a powerful way to encapsulate a complex series of async Interactor requests and perform them as a single action which participates in Swift's async/await concurrency environment.

Instead of instantiating Action Sequence classes directly, you build the sequence types declaratively using configuration object chains. There are four main building blocks when assembling a sequence configuration:

**`ActionConfiguration`**: A step that handles a single Interactor action type.  
**`ActionSequenceConfiguration`**: An ordered pipeline of steps that run one after the other.  
**`ActionGroupConfiguration`**: An action collection that runs multiple child actions concurrently, then merges their results into one value.  
**`ActionBranchConfiguration`**: A special branching type that evaluates conditions at runtime and runs the first matching path.

Here's a minimal example of a two-step sequence that retrieves notes and then saves them. 

```swift
let retrieveNotesAction = ActionConfiguration<AppInteractorType, AppContentType, NotesDatasource>(
    interactorType: .notes,
    action: .retrieve,
    assistant: .basicAsync,
    identifier: StepType.retrieve)

let saveNotesAction = ActionConfiguration<AppInteractorType, AppContentType, NotesDatasource>(
    interactorType: .notes,
    action: .save,
    assistant: .custom(NotesSaveAssistant()),
    identifier: StepType.save)

let sequence = ActionSequenceConfiguration<AppInteractorType, AppContentType>()
    .step(retrieveNotesAction)
    .step(saveNotesAction, inputTransformer: NotesTransformer())

let result = await destination.performActions(configuration: sequence)
```

Each step automatically creates an output conduit that forwards the preceding step's output content to the next step. You can also supply an optional transformer to transform the incoming content if the two steps have different content shapes.

For a full walkthrough covering groups, branching, conditions, result handling, and cancellation, see the **[Action Sequence Guide](ActionSequenceGuide.md)**. Please also see the [ActionSequence](../Examples/SwiftUI/ActionSequence/) example project.

## Next Steps

Now that you've had an overview of the major concepts in Destinations, please check out the [Examples projects](../Examples/) to see Destinations in action in UIKit and SwiftUI, or dive deep into the source [Documentation](https://poetmountain.github.io/Destinations/).
