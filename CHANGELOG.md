### 3.3.0
#### Features
##### General
* Custom async Interactor assistants can now transform the result content type of Interactor requests with a new `resultTransformer` property on `AsyncInteractorAssisting` and no longer need to override `resolveAsyncRequest(destination:actionType:content:resultTransformer:)`. The property defaults to `nil`, so existing assistants are unaffected. See [Converting a custom assistant's results](Guides/UserGuide.md#converting-a-custom-assistants-results) in the User Guide.
##### SwiftUI
* Destinations now stays in sync when a user navigates back in a `NavigationStack` with system controls: the system back button, the edge swipe and content swipe gestures, and the back button's history menu, including popping several screens at once. A custom back button from the `goBackButton` modifier is no longer required, and you can use the system back button instead. If you need to continue using `goBackButton`, note that it hides the system back button, which also disables the system's swipe-back gestures and the back button's history menu. See [System navigation](Guides/UserGuide.md#system-navigation) in the User Guide.
* Sheets can now size themselves to fit their content. Include the new `.fitsContent` detent in the `presentationDetents` of a `ViewSheetPresentationOptions` model, optionally alongside other detents like `.large`. The sheet follows its content's height as it changes. See [Sheet sizing](Guides/UserGuide.md#sheet-sizing) in the User Guide.
* A new `contentAlignment` property has been added to `ViewSheetPresentationOptions`, which positions a sheet's content when the sheet is larger than its content. The default is `.center`.
* A sheet's selected detent can now be tracked and changed. Provide an `initialDetent` in `ViewSheetPresentationOptions`, which must be one of its `presentationDetents`. The presenting state model can then read and set `sheetPresentation.selectedDetent`, and views inside the sheet can use the new `destinationSheetSelectedDetent` environment value.
* On iOS 18 and later, a sheet's `PresentationSizing` can now be set with the new `presentationSizing` parameter of `ViewSheetPresentationOptions`'s initializer. Any `PresentationSizing` is supported, including `.page`, `.form`, `.fitted`, sizings modified with `fitted(horizontal:vertical:)` or `sticky(horizontal:vertical:)`, as well as custom sizings. Presentation sizing only affects sheets in regular size classes such as iPad. See [Sheet sizing](Guides/UserGuide.md#sheet-sizing) in the User Guide.
* On iOS 27 and later, a sheet's `PresentationPlacement` attribute can now be set with the new `presentationPlacement` parameter of `ViewSheetPresentationOptions`'s initializer, optionally alongside a `presentationSizing`. Like presentation sizing, placement only affects sheets in regular size classes such as iPad.
* A Destination presented in a column of a collapsed `NavigationSplitView`, such as on iPhone or the outer display of iPhone Duo, is now shown. To do so, pass the new `preferredCompactColumn` binding of `NavigationSplitViewDestination` to your `NavigationSplitView`'s `preferredCompactColumn` parameter. Its value is updated when a Destination is presented in a column, and can be changed with the new `updatePreferredCompactColumn(column:)` method. `NavigationSplitViewDestination`'s initializer has a new `preferredCompactColumn` parameter which sets the column shown when the split view first collapses. See [Split View collapsing](Guides/UserGuide.md#split-view-collapsing) in the User Guide.
* `NavigationSplitViewDestination` now holds the `NavigationSplitView`'s column visibility, so it no longer needs to be kept in your `View`. Instead, pas the new `columnVisibility` binding to your `NavigationSplitView`'s `columnVisibility` parameter. Its initial value can be set with the new `columnVisibility` parameter of the initializer, and it can be changed with the new `updateColumnVisibility(visibility:)` method.
##### UIKit
* Destinations now stays in sync with pops from the system back button, the swipe gestures, and the back button's history menu, including popping several screens at once. Destinations updates its state when the pop transition finishes, so a swipe the user cancels no longer affects it.
* Sheets the user dismisses with system navigation actions, such as a swipe, are now removed from the Flow automatically. The `endAppearanceTransition()` method override that sheet view controllers previously needed to accomplish this is no longer necessary. Existing overrides continue to work.
* Sheets can now size themselves to fit their content with the new `fitsContent(in:)` detent, created in the `configurationClosure` of a `ControllerSheetPresentationOptions` model. A SwiftUI View presented in a `SwiftUIContainerController` resizes the sheet automatically when its size changes. For other content, call the new `invalidateFitsContentDetent()` method on the content's Destination after its height changes.
* A new `dismissSheet()` method on `ControllerDestinationable` dismisses the sheet the Destination is presented in, so this should be used with sheet close buttons instead of rolling your own `performSystemNavigationAction(navigationType: .dismissSheet, options:)` call. Because it searches the view hierarchy it can be either be called from the sheet's root controller or one beneath it.
* On iOS 18 and later, a `UITabBarController` managed by Destinations can now use `UITab` objects, which allow its tabs to display as a sidebar, such as on iPad or the inner display of iPhone Duo. Implement the new `customizeTab(for:controller:)` method of `TabBarControllerDestinationInterfacing` to return a `UITab` for each tab, and set the controller's `mode` to `.tabSidebar`. Destinations keeps the selected tab in sync when the user selects a tab in the sidebar. Its default implementation returns `nil`, which keeps the existing tabs based on view controllers. See [Tab bar sidebars](Guides/UserGuide.md#tab-bar-sidebars) in the User Guide.
* Popovers can now be configured with the new `popoverConfigurationClosure` property of `ControllerSheetPresentationOptions`, which is called when the `presentationStyle` is `.popover`. The closure receives the `UIPopoverPresentationController` and the presenting controller so that you can set the popover's anchor with its `sourceView`, `sourceItem`, or `barButtonItem` properties.
* On iOS 27.1 and later, SwiftUI content hosted in a `SwiftUIContainerController` now determines whether the system's vertical bar is used, so the `toolbarVerticalBehavior(_:)` modifier takes effect. Previously the container's own default behavior was used.
#### Fixes
##### General
* An `ActionBranch` that has no matching path conditions and which has no `.otherwise` fallback now always fails with `ActionError.cancelled(partialResults:)`. Previously, when the incoming content wasn't `nil` the branch returned `.success()`, silently stopping the rest of the sequence.
* `ContentTransformerWrapper`'s `transform(result:)` method is now public. An action sequence step that uses a custom Interactor assistant can supply a result transformer with its `ActionConfiguration`'s `resultTransformer` parameter, and if the custom assistant overrides `resolveAsyncRequest(destination:actionType:content:resultTransformer:)`, it can now apply that transformer with this method. To transform content types with the built-in assistants, use the `transformer(request:result:)` assistant type instead. See [Transformers](Guides/UserGuide.md#transformers) in the User Guide.
##### SwiftUI
* Detents applied directly to a sheet's content with `presentationDetents` are no longer overridden when the sheet's `ViewSheetPresentationOptions` don't specify detents.
* A sheet presented in place of another sheet no longer keeps the previous sheet's detents when its options don't specify any.
* `ViewSheetPresentationOptions` now correctly stores its `presentationDetents` when no `presentationMode` is provided.
* Destinations now stays in sync when the user navigates back between the columns of a collapsed `NavigationSplitView`, such as with the system back button, including columns which contain a `NavigationStack`. Previously the Flow's current Destination remained the last one presented. To make this work, each column's content must be displayed with a `BindableContainerView`. See [Split View collapsing](Guides/UserGuide.md#split-view-collapsing) in the User Guide.
* Presenting a Destination in a `NavigationSplitView` column which contains a `NavigationStack` no longer replaces the column's `NavigationStack` with the presented Destination's view. The presented Destination is pushed onto the column's stack.
* A `NavigationSplitViewDestination`'s initial current Destination is now the one specified in its `preferredCompactColumn`, or the sidebar if none is specified. Previously it was whichever column was set up last, which could differ between launches.
* Navigating back in a `NavigationStack` with the `goBackButton` modifier or `moveBackInNavigationStack()` now runs the back navigation's completion only once. Previously it ran a second time when the previous `View` disappeared, which logged a duplicate presentation message and could reset the Flow's current Destination if another Destination was presented before the `View` finished disappearing. `goBack` presentations no longer set `shouldDelayCompletionActivation` to `true` automatically.
##### UIKit
* The system's swipe-back gestures now work in view controllers displayed within a `UINavigationController` which is managed by Destinations.
* Popping several screens at once, such as from the back button's history menu, no longer fails to remove the intermediate Destinations in the Flow and the navigator's path.
* Dismissing a sheet whose content isn't a `UINavigationController` no longer removes the controllers of the navigation controller that presented it. Sheet controllers no longer needs to be placed in a `UINavigationController` for UIKit-based sheet presentations to function properly.
* The `presentationStyle`, `transitionStyle`, and `transitionDelegate` properties of `ControllerSheetPresentationOptions` are no longer ignored by UIKit. Note that the `configurationClosure` closure is now only called when the presentation style utilizes a `UISheetPresentationController`, and not for styles like `.fullScreen` or `.custom`.
* Presenting a popover without an anchor no longer crashes on iPad. A popover without an anchor is now centered over the presenting controller's view without an arrow and a warning is logged.
* A popover which adapts to a sheet in compact size classes, such as on iPhone, is now removed from the Flow when the user swipes the sheet away. Previously the popover remained the Flow's current Destination, which prevented any further presentations.
* A Destination presented in a column of a collapsed `UISplitViewController`, such as on iPhone or the outer display of iPhone Duo, is now shown. Previously the presented Destination's controller was added to the column without the column being displayed.
* Destinations now stays in sync when the user navigates between the columns of a collapsed `UISplitViewController`, such as going back from the secondary column to the primary column with the system back button. This includes two- and three-column split views whose columns contain navigation controllers. Previously, the Flow's current Destination remained the last one presented, causing later presentations to fail. To accomplish this, `ControllerFlow` becomes the split view controller's delegate if your app hasn't assigned one. Apps that use their own delegate can call the new `updateCurrentDestinationForVisibleColumn()` method of `SplitViewControllerDestinationable` from it. See [Split View collapsing](Guides/UserGuide.md#split-view-collapsing) in the User Guide.
* Presenting a Destination that doesn't reside in a `NavigationStack`, in a `UISplitViewController` column which contains a SwiftUI view hosted directly in a `SwiftUIContainerController`, now replaces that column's Destination. Previously the presentation failed.
* A `SplitViewControllerDestination`'s initial current Destination is now its primary column's content. Previously it was whichever column was set up last, which could differ between launches.
* Presenting a Destination in a `UISplitViewController` column whose root isn't a navigation controller now removes the Destination it replaces from the split view and the Flow. Previously the replaced Destinations wrongly accumulated in the Flow's active Destinations, and the column continued to report the original Destination as its root.
* A controller added as a child by Destinations, such as the root Destination's controller added to the Flow's base controller or a Destination presented with `addToCurrent`, is now constrained to fill its parent's view so it resizes along with it. Previously its view kept the main screen's size, so on the inner display of iPhone Duo an app could be laid out at the outer display's width.
* Replacing the Destination in one tab of a `UITabBarController` no longer breaks the other tabs. Previously each tab was rebuilt from the Destination at the top of its navigation stack so that a tab containing a navigation controller with pushed Destinations lost its navigation controller, and its top Destination became the tab's root.
* Presenting a Destination with `replaceCurrent` presentation type when the parent controller isn't a `UINavigationController` now removes the replaced controller's view.
#### Breaking changes
* An `ActionBranch` with no matching condition and no `.otherwise` fallback now correctly fails with `ActionError.cancelled(partialResults:)`, where it previously returned `.success()` when the content wasn't nil. If you relied on a branch completing silently with a `.success()` when nothing matches, add `.otherwise(.skip)` to the branch, which also continues the sequence with the steps after the branch, or handle the returned `.cancelled`.
* Rare: `DestinationPathNavigating` has new requirements if you have implemented a custom navigator (most projects will never need one): `isUpdatingPathInternally`, `removalHandler`, and `navigationPathDidChange(from:)`. `DestinationNavigator` implements them. If you have a custom conforming type, add these properties and call `navigationPathDidChange(from:)` whenever `navigationPath` changes.
* Rare: `SheetPresentationConfiguring` has new `contentAlignment` and `selectedDetent` requirements if you have implemented a custom conforming type (most projects will never need one). `SheetPresentation` implements them.
* Rare: `NavigationSplitViewDestinationable` has new `preferredCompactColumn`, `updatePreferredCompactColumn(column:)`, `columnVisibility`, and `updateColumnVisibility(visibility:)` requirements if you have implemented a custom conforming type (most projects will never need one). `NavigationSplitViewDestination` implements them.

### 3.2.4
#### Features
* Added an agent skill which can be used in both Xcode's agent conversations and external tools. Destinations is a flexible framework, but there are preferred patterns and this skill can help focus agents on using those patterns and best practices when building app features. It also includes an additional `/new-destination <Name>` action that can scaffold barebones Destination modules (Provider, state model, and View). See the [skill README](skills/README.md) for installation instructions. Please note that despite the presence of this skill, the vast majority of the Destinations library is still written by a human, and I always expect that to be the case.
#### Fixes
* `performActions(for:content:)` now runs any action collection bound to an Event, including an `ActionGroupConfiguration`. Previously it incorrectly only accepted `ActionSequenceConfiguration`, so an `ActionGroupConfiguration` action assigned to an Event failed with `interactorNotFound`. Non-collection action configurations now return `incompatibleType`.
* The async `performAction(for:content:)` now performs presentations through the non-async implementation, so `.navigationStack(type: .goBack)` presentations go back in the navigation stack as they do with the non-async version. Previously it returned a misleading `interactorNotFound` error for presentation Events.
* The async `performAction(for:content:)` now returns a new `DestinationsError.presentationResultNotSupported` error for presentation events instead of a misleading interactorNotFound. The presentation is still performed, however it is encourage to use the non-async version of this method for Destination presentations.
* Added additional tests.

### 3.2.3
#### Features
* Added a new `transformer(request:result:)` Interactor assistant type. It provides a basic async assistant that can transform content types using the supplied transformers when the Interactor's `Request.RequestContentType` or `Request.ResultData` differ from the Destination's `ContentType`. Unless you need to provide custom logic or dynamic handling of content transformations, the `transformer` type can handle most interactor events without the need to create a custom assistant. These transformers conform to `ContentTransformable`, the same protocol as the transformers used in ActionSequences. As they are scoped to simple type transformations, you can reuse these as you see fit.
 See [User Guide](Guides/UserGuide.md) for more details.
* Added `resolveAsyncRequest(destination:actionType:content:resultTransformer:)` to `AsyncInteractorAssisting`. It's the single path through which an async assistant's result reaches the Destination: both the async `performAction(for:content:)` and action sequence steps call it. Its default implementation calls the assistant's `asyncRequest(destination:actionType:content:)` and converts the Interactor's `Request.ResultData` to the Destination's `ContentType`, using a supplied transformer or else a direct cast. Most custom assistants only need to implement `asyncRequest`; override `resolveAsyncRequest` when your Interactor's `ResultData` is a different type than the Destination's `ContentType`, converting the result there.

### 3.2.2
* Breaking: The protocol `SheetPresenting`, which enables sheets to be presented via Destinations, must now reside on state models instead of your Views. This change allows you to assign a custom `dismissedClosure` per sheet presentation from the state model. Please update all your sheet-presenting Destinations to conform their state models to `SheetPresenting`.
* A runtime check has been added to prevent a sheet destination from being presented if a sheet is already currently presented by a Destination. App execution will continue, but Destinations will log an error.


### 3.2.1
#### Features
* Output conduits are now built automatically by the `.step()`, making the `.output()` chainable method unnecessary. Transformers are now passed into into the `.step()` directly via the `inputTransformer` parameter. Please note that as with the old `.output()` method, transformer objects passed into the `.step()` method should transform the output of the previous step to prepare for passing to the Action of the current step. The `.output()` method is now deprecated and will be removed in a future version.
* The default assistants created for `.basic` and `.basicAsync` assistant types can now be used to pass content that is the same type as as the Interactor's Request's `RequestContentType` and `ResultData` types.
* `InteractorRequestConfiguring` (the protocol which Interactor request objects conform to) now has an initializer which allows you to pass in a content model. This allows you to pass in state with the request model in a standardized way.
* Added a preflight check for `.basic` and `.basicAsync` assistant types when building assistants for an `Action` to verify that the `ActionConfiguration`'s `ContentType` and its Interactor's `Request.ResultData` are the same types.
* Actions can now support Interactors whose Request's `ResultData` is different than the Action's `ContentType`. When an Action has an Interactor with a different `ResultData` type, the custom assistant must be used to transform the `ResultData` into a `ContentType` type.
#### Fixes
* Fixed the state model's `configureInteractor()` callback method firing twice within a UIKit-based `ControllerDestination`.

### 3.2.0
#### Features
* Added Action Sequences, a powerful way to encapsulate a complex series of async Interactor requests and perform them as a single action. You can either associate them with an Event type and call them similarly to normal Interactor requests, or build sequences at runtime for more control and flexibility. There's two collection types available, `ActionSequence` and `ActionGroup`. The former runs a series of actions in sequence, while the latter runs a series of actions in parallel. Because you can also nest sequences or groups in other groups, or groups in sequences, this provides tools to build really complex actions. `ActionBranch` provides a way to declare branching actions based on passed-in conditions. Please see the [Action Sequences Guide](Guides/ActionSequences.md) for more details.
* Added `preflightIgnoredEvents` array to Providers. This property defines Events that should be ignored by Provider preflight checks. This is useful for scaffolding a Destination or using an Event internally without tying it to an explicit action within the Provider.
* Implemented an async version of the `performAction` method on `Destinationable` and `asyncRequest` on `AsyncInteractorAssisting`.
* Added a new ActionSequence example project.
#### Fixes
* Fixed `configureInteractor(:)` not being called on a state model if Interactors were added to the Destination before the View was attached in the Provider.
* Fixed various library warnings.

### 3.1.1
* Added a new convenience property `stateModel` on `DestinationInterfacing` to directly access your state model objects from a View or UIViewController. If you need add a Binding to a state model property from your View you can still use the full path `$destinationState.stateModel.someProperty`.
* Updated example projects and tests.
* Rewrote parts of the README and UserGuide for better clarity.

### 3.1.0
#### Features
* Created a new `StateModeling` type that sits in the destination state object. This state model is designed to move business logic and interactor handling out of Destination objects. This allows state objects to be easy to swap out as well as removing the need to create custom Destinations in most cases.
* The `StateModeling` method `handleEvent(_ type: EventType, content: ContentType?)` provides a central way to pass events from your user interfaces to trigger interface presentations and Interactor requests.
* `@AutoCaseIterable` macro now supports enums with associated values that are enums, if they are also `CaseIterable`. Please see the documentation and example projects for more details.
#### Changes
* `UserInteractionType` has been renamed to `EventType` everywhere in Destinations. This conceptual change was made to better generalize this type, as events can be triggered from user interactions, but also via the state model's logic.
#### Fixes
* Fixed regression causing UIKit tab bar taps to not update the current destination in Flows
* Fixed `isVisible` in `prepareForAppearance(isVisible:)` not being set to true for the sidebar column in split view controllers.

### 3.0.0
#### Features
* Added the `moveToNearest` presentation type for SwiftUI and UIKit projects, which finds the nearest Destination of the type specified by the `DestinationPresentation`'s `destinationType` in the view hierarchy and makes it the current Destination, starting from the current Destination and moving upwards in the hierarchy. Typically this presentation type would be used to move to another view higher in a navigation stack.
* Added runtime preflight checks to Flows to ensure they are properly configured. The `providersPreflight()` method on Flows raises a runtime assert if any Routes in a Flow do not have a Provider assigned to them. This method is called automatically and no user implementation is necessary. The initializer for `ViewFlow` and `ControllerFlow` include a `routesToIgnore` parameter in their initializers to provide Destination routes that should not be checked by this preflight code.
* Added runtime preflight checks to Providers to ensure they are properly configured. The `prepareForProviding()` method on Providers verifies that the Provider is configured correctly and is ready for providing Destinations. It determines whether all user interactions have a presentation or interactor action assigned to them, as well as whether a `EventType` has been incorrectly assigned to both a presentation and an interactor action. A failure of these checks will raise runtime asserts if there is an issue. Both of these methods are called automatically and no user implementation is necessary.
* Added an `AutoCaseIterable` macro to enable automatic conformance to `CaseIterable` to any enums you apply it to, even when an enum has cases with associated values. `RoutableDestinations` and `EventTypeable` protocols now require `CaseIterable` conformance, so adoption should be easier and eliminate the need to manually update an array of enum cases.
* Interactor request configurations are now saved in `AppDestinationConfigurations` (accessible via `destinationConfigurations` property in  `Destinationable`'s `internalState`). This change allows the configurations to be accessed by the Destination at runtime. This allows for instance the action type of the Interactor request to be abstracted away from the Destination.
* Removed the need to pass in `actionType` to interactor assistant initializers.
* Added an advanced usage example project which shows how to set up dynamic runtime routing.
#### Changes
* Renamed `Destinationable`'s `performInterfaceAction` method to `performAction`. `performInterfaceAction` has been marked as deprecated and will be removed in a future version. Please migrate your code to use the `performAction(for:content:)` method instead.
* In previous versions the `moveToNearest` presentation type had an associated value that defined the Destination type to move to. This has been removed and the type is now defined by the `DestinationPresentation`'s `destinationType` property.
* Removed the deprecated `assignRoot` and `startItemsRetrieval` methods.

### 2.3.6
* Fixed compilation failure for Archive builds introduced in version 2.3.2.

### 2.3.5
* Added an `isVisible` parameter to `Destinationable`'s `prepareForAppearance()` method. It represents whether this Destination will actually be visible on-screen when it is presented. If this Destination was presented within the middle of a destination path presentation, it would be `false`. This is useful for instance if you wish to avoid calling setup tasks unless it is the final Destination in a path presentation.
* Added a `wasVisible` parameter to `Destinationable`'s `prepareForDisappearance()` method. It represents whether this Destination which is disappearing was actually visible on-screen. If this Destination was presented within the middle of a destination path presentation, it would be `false`.
* Fixed `cleanupResources()` being called twice in some cases on Destinations that implement it.
* Fixed `NavigationSplitViewDestinationable` not calling `prepareForPresentation()` when presenting Destinations.

### 2.3.4
* Added `prepareForAppearance()` and `prepareForDisappearance()` Destination methods. These methods can be implemented in your Destination classes to call setup or teardown tasks when a Destination's UI element is presented or removed from the screen, and are generally more reliable than using native UI hooks.
* Updated tests

### 2.3.3
* Fixed issue with `moveToNearest(destination: DestinationType)` presentation failing to set a `ViewFlow`'s `currentDestination`. 

### 2.3.2
* Added the `moveToNearest(destination: DestinationType)` presentation type for SwiftUI, which finds the nearest Destination of the specified type in the view hierarchy and makes it the current Destination, starting from the current Destination and moving upwards in the hierarchy. Typically this presentation type would be used to move to another `View` higher in a `NavigationStack`. Note that this presentation type is currently not implemented for UIKit-based Flows.

### 2.3.1
* Programmatically moving back in a SwiftUI `NavigationStack` may now also be accomplished by using a `DestinationPresentation` interface action with the `.navigationStack(type: .goBack)` presentation type.

### 2.3.0
* Added a new closure property `dismissedClosure` to `SheetPresentation`, enabling the ability to provide code that is run after a SwiftUI sheet is dismissed by Destinations.
* Added the `moveBackInNavigationStack()` method to `ViewDestinationable`, enabling the ability to programmatically move back in a `NavigationStack`. Call this method from a Destination if you would like to move to the previous Destination in the navigation stack without the user tapping the Back button.
* A reference to a `DestinationPathNavigating` navigator is now accessible from a Destination's internalState property when it's presented within a SwiftUI `NavigationStack` or a custom navigation object.
* Fixed the default presentation completion closure not running when Destinations moves back in a SwiftUI `NavigationStack`.
* Updated tests

### 2.2.5
* Fixed presenting a destination path in SwiftUI using replaceRoot with a navigation stack
* Fixed SplitViewControllerDestinationable's currentDestination method in iOS 26 (there is an issue in iOS 26 where the navigationController property has no value for some controllers in a column)
* Updated tests

### 2.2.4
* Added ability to turn off the iOS 26 Liquid Glass background in BackNavigationModifier's back button.

### 2.2.3
* Fixes for `replaceRoot` with `destinationPath` presentation types in SwiftUI and UIKit objects.
* Fixed `NavigatingViewDestinationable`'s `replaceChild` not being called for `replaceCurrent` presentations.

### 2.2.2
* Action assistants can now modify a presentation's presentation type by setting the `presentationType` property of an `InterfaceAction`'s `InterfaceActionData` object. One way to do this would be to pass in a presentation type via the `content` property of the `performInterfaceAction` method and assign that in the assistant. This change allows more runtime dynamic control of how Destinations are presented from user interactions, such as dynamically creating a path of multiple Destination presentations at runtime.
* Presentations using the `destinationPath` presentation type to present multiple Views in a NavigationStack now animate by default in order to fix the NavigationStack sometimes not presenting all of the Views.

### 2.2.1
* Action assistants can now modify a presentation's destination type by setting the `destinationType` property of an `InterfaceAction`'s `InterfaceActionData` object. One way to do this would be to pass in a Destination type via the `content` property of the `performInterfaceAction` method and assign that in the assistant. This change allows more runtime dynamic control of which Destinations are presented from user interactions.

### 2.2.0
#### Features
* Added a `replaceRoot` presentation type. This type removes all active Destinations in the Flow and sets a new root Destination. This is useful in use cases such as a user signing out, where you need to remove all the current UI and present a new screen.
* Added a `cleanupResources()` method to `AbstractInteractable` which is called when an Interactor's Destination is about to be removed from the Flow. You can implement this method in your Interactors to remove any resource references and stop any in-progress tasks.
#### Fixes
* Fixes to address Xcode 26 concurrency warnings
* `AsyncInteractable` now conforms to the `ResultData` type from its Request
* Fixed `DefaultAsyncInteractorAssistant` not calling `handleAsyncInteractorResult`; it was previously calling the non-asynchronous method version.
* Fixed `replaceCurrent` presentation type not replacing single Views (`replaceCurrent` was not working when there was a single active Destination in a `ViewFlow`)
* Updated example projects and tests
#### Changes
* The `assignRoot(rootController:)` method on `ControllerFlowable` is deprecated and will be removed in a future version. Please use the new `assignBaseController(_:)` method instead.

### 2.1.0
* Fixes for Swift 6.1 compiler issues with generics and associated type complexity.

#### 2.0.0
* Interactors now support a separate type for passing in request state.
* Interactor assistants are no longer tightly coupled to a Destination, allowing assistants to be reused with multiple Destination types with no changes.
* Default interactor assistants have been added for simple use cases where state does not need to be sent with requests. `InteractorConfiguration` has been updated to accept a new `assistantType`, and these default assistants are represented by the types `basic` and `basicAsync`, for synchronous and async assistants respectively. If you need a custom assistant, use the `custom(assistant:)` type instead.
* Interactors now have a new method `prepareForRequests()` which can be called to to configure an Interactor before use. Typically you might want to call this from a Destination's `configureInteractor()` method.
* Most internal state properties on Destination classes have been moved to a new `DestinationInternalState` state object (as well as a secondary `GroupDestinationInternalState` state object for Destination classes conforming to `GroupedDestinationable`). Any existing properties on your Destination classes which duplicate these state objects can be safely removed.
* Destination classes have a new `prepareForPresentation()` method which should be used to initialize any state, datasource retrievals, etc. before the Destination is presented.
* Destination classes have new `handleInteractorResult(result:, for:)` and `handleAsyncInteractorResult(result:, for:)` methods to handle the results of Interactor operations.
* Automated the setup of Interactor assistants and Destination presentations when a Provider builds a Destination. Manually calling `buildPresentations()` and manually setting up Interactor assistants is no longer necessary within the Provider `buildDestination(...)` method.
* Updated the basic SwiftUI example project to include an example of an Interactor that returns a continuous stream of result values using AsyncStream. See the new "Counter" tab in the example app.

#### 1.2.0
* Improved support for SwiftUI content hosted within UIKit controllers using `SwiftUIContainerDestination`. New SwiftUI content can now be presented from a UIKit-based Destination without any knowledge of the SwiftUI navigation stack. Destinations will automatically handle this use case when targeting a `SwiftUIContainerDestination` which contains a `NavigationStack`, when specifying a `DestinationPresentation`'s `presentationType` as a `navigationController()` or `splitView()`.
* Updated tests and example projects. The "SplitViewUIKitExample" project has been updated to showcase this functionality.
* Package.swift has been updated to formalize a Swift 6 requirement.

#### 1.1.0
* Destinations now supports split views: `UISplitViewController` on UIKit and `NavigationSplitView` on SwiftUI. You can present or target them with the new presentation type `splitView(column: SplitViewColumn)`.
Example:
```swift
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail,
                                                       presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)),
                                                       assistantType: .custom(ChooseColorFromListActionAssistant()))
```
* Moved the `navigator` property out of the `NavigatingDestinationInterfacing` protocol and into a new Destination state type `NavigationDestinationInterfaceState`, in order to reduce setup requirements of `NavigationStack`-containing `View`s. The `navigator` can now be accessed from the `View` through the `destinationState` state object.
* Fixed Flow objects not removing Destinations that are children of `GroupedDestinationable` objects when they are removed internally by the group.
* Renamed `DestinationsOptions` to `DestinationsSupport`.
* Updated tests and example projects.

#### 1.0.2
* Fixed Swift strict concurrency issues
* Fixed `replaceCurrent` presentation type not removing Destinations on UIKit in navigation controllers
* Fixed `ControllerFlow` not properly updating current Destination when presentation switches tabs
* Fixed `replaceCurrent` presentation type for SwiftUI
* Updated Package.swift to use 6.0 swift tools
* Updated tests

#### 1.0.1
Added the ability to disable animations when presenting a Destination in a navigation stack, either for SwiftUI's `NavigationStack` or UIKit's `UINavigationController`. You can add navigation presentation options on a per-Destination basis by setting a `NavigationStackPresentationOptions` model on a `DestinationPresentation`'s `navigationStackOptions` property. 

Note that the `destinationPath` presentation type will automatically disable the navigation stack presentation animations of all of its Destination presentations to better support deep linking use cases. This default behavior can be overridden by adding a `NavigationStackPresentationOptions` model with its `shouldAnimate` property set to true for each `DestinationPresentation` you want to change.

#### 1.0.0
Initial release
