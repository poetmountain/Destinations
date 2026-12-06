# Action Sequences

Action sequences are a powerful way to encapsulate a complex series of async Interactor requests and perform them as a single action which participates in Swift's async/await concurrency environment. Where a single `InteractorConfiguration` maps one event to one request, action sequences describe a series of linear steps such as an API request, background processing, or other self-contained work as a graph that runs end-to-end in a managed Swift concurrency task. A sequence step can represent a single `Action`, a group of requests running in parallel in a TaskGroup with `ActionGroup`, or a branch that forks to one of several paths based on condition objects.

What makes this powerful is that all sequence step types conform to `ActionPerformable`, and both `ActionSequence` and `ActionGroup` accept arrays of `ActionPerformable` objects. This means that you could have a sequence with several groups in series, a group of child sequences, or even a group of child groups, and nest them as much as you want to create complex and branching "recipes" of tasks.

Instead of instantiating Action Sequence classes directly, you build the sequence types declaratively using configuration object chains. There are four main building blocks when assembling a sequence configuration:

**`ActionConfiguration`**: A step that handles a single Interactor action type.  
**`ActionSequenceConfiguration`**: An ordered pipeline of steps that run one after the other.  
**`ActionGroupConfiguration`**: An action collection that runs multiple child actions concurrently, then merges their results into one value.  
**`ActionBranchConfiguration`**: A special branching type that evaluates conditions at runtime and runs the first matching path.

## Building a Sequence

This is the basic flow in an Action Sequence. Output conduits are the glue between each sequence step, passing the output from the previous Action and transforming it with a Transformer object to a format that the next sequence step expects, before passing it on.

[Action] -> [Output Conduit] -> [Transformer] -> [Action]

### Sequence Steps

Each step in a sequence is represented by an `ActionConfiguration` object. It names the Interactor to call, the Interactor's action to perform, and the Interactor assistant to use.

```swift
let retrieveStep = ActionConfiguration<AppInteractorType, AppContentType, NotesDatasource>(
    interactorType: .notes,
    action: .retrieve,
    assistant: .basicAsync,
    identifier: StepType.retrieve)
```

The `identifier` parameter can be `nil`, but setting one is recommended when you want to look up a specific step's result afterward. It can be any type that conforms to `ActionIdentifying`, but an enum case is the recommended choice.

When you need custom logic in a step's request — for example, attaching specific parameters from the content flowing in — pass a custom assistant via `.custom(...)`:

```swift
let saveStep = ActionConfiguration<AppInteractorType, AppContentType, NotesDatasource>(
    interactorType: .notes,
    action: .save,
    assistant: .custom(NotesAssistant()),
    identifier: StepType.save)
```

If a step's Interactor uses its own request or result types rather than the Destination's content type, you can transform them with the `.transformer(request:result:)` assistant type. A custom assistant transforms its results with its own `resultTransformer` property, and a step that uses a custom assistant can override that transformation by supplying a result transformer with the `resultTransformer` parameter. See [Transformers](UserGuide.md#transformers) in the User Guide for an overview of transformer usage.

### Chaining Steps

An action sequence is represented by an `ActionSequenceConfiguration` object. This object offers a chainable `.step(_:inputTransformer:)` method that allows you to attach step configuration objects, with the chain's sequence mirroring the order in which the sequence will run:

```swift
let config = ActionSequenceConfiguration<AppInteractorType, AppContentType>()
    .step(retrieveStep)
    .step(processStep)
    .step(saveStep)
```

### Passing Results Between Steps

Each sequence step automatically creates an output conduit that forwards the preceding step's output content to the next step. When the next step expects a different content shape (e.g. a data model with a file reference instead of retrieved image data), supply an *input transformer* on the step that should receive the transformed value. It converts the *previous* step's output before this step receives it:

```swift
.step(retrieveImages)
.step(saveImages, inputTransformer: ImageToFileTransformer())
```

Note that `inputTransformer` has no effect on the first `.step()` call in a chain, since there's no previous step to transform from.

Transformers conform to `ContentTransformable`, which requires a single `transform(input: Input) throws -> Output` method where `Input` and `Output` both conform to `ContentTypeable`. More specifically, they should both belong to the same enum content type defined by the `ActionSequenceConfiguration` object. This differs from the request and result transformers which convert an Interactor's own types; see [Transformers](UserGuide.md#transformers) in the User Guide.

```swift
struct ImageToFileTransformer: ContentTransformable {

    func transform(input: AppContentType) throws -> AppContentType {
        guard case .image(let model) = input else {
            throw SequenceError.unexpectedContent
        }
        guard let data = model.image.pngData() else {
            throw ExampleError.invalidImage
        }

        return .imageFile(ImageFile(data: data, url: model.url))
    }
}
```

If the transformer throws, the sequence fails immediately with that error, propagating it through the `.failure` result.

## Groups

An `ActionGroup` is an `ActionPerformableCollection` conforming type which runs multiple child actions concurrently via a Swift `TaskGroup`. Because it conforms to `ActionPerformable` it may be used as a sequence step, inside another group, or act as a top-level action collection. You should not instantiate an `ActionGroup` directly. Instead you should create an `ActionGroupConfiguration` object to define it, and used in conjunction with `Destinationable`'s `performActions(configuration:content:)` method.

```swift
let steps: [any ActionConfiguring<AppInteractorType, AppContentType>] = [stepA, stepB, stepC]

let group = ActionGroupConfiguration<AppInteractorType, AppContentType>(
    actions: steps,
    merger: MyResultsMerger(),
    identifier: StepType.parallelGroup)
```

### Child failure behavior

Each child's `shouldEndParentTaskOnFailure` flag controls what happens when that child fails:

 - **`true`**: The group immediately calls `cancelAll()` on its remaining siblings, builds a group-level `ActionResult` containing all results collected up to that point plus the failing child's failure result, and returns `ActionError.cancelled(partialResults:)`. Siblings that had not yet completed are cancelled.

 - **`false`**: The group records the failure and lets all remaining siblings run to completion. Once every child has finished, the group builds a single group-level `ActionResult` whose `origin` property includes child results for every task's success or failure, then returns `ActionError.cancelled(partialResults:)`. The merger is not called because not all children succeeded.
 
### Passing the results

When all of an `ActionGroup`'s children finish their actions, a merger object combines their individual results into a single content value that is passed to the next step. The group passes this content value and all of the group's child results via a single `ActionResult`, and passes the merged value on through its output conduit. Merger objects must conform to `ActionResultsMerging`, which provides one method that receives an array of `ActionResult`s containing the children's outputs, and returns a single merged content value:

```swift
struct MyResultsMerger: ActionResultsMerging {
    func merge(results: [ActionResult<AppContentType>]) throws -> AppContentType {
        let allItems = results.compactMap { result -> [MyItem]? in
            guard case .items(let items) = result.content else { return nil }
            return items
        }.flatMap { $0 }
        return .items(allItems)
    }
}
```

## Branching Paths

An `ActionBranch` is an `ActionPerformable` conforming type which selects and runs one of several actions based on provided conditions, evaluated against the current content and previous results in a sequence and runs the first path whose conditions return `true`. Branches are mainly only used as a step in an `ActionSequence`.

`ActionBranch` evaluates its `BranchConditionable` conditions in declaration order and runs the first path whose condition (or conditions, if a group condition like `AllSatisfyCondition` or `AnySatisfyCondition` is used) returns `true`. If no condition matches and there's no fallback action, the branch fails with `ActionError.cancelled(partialResults:)`. To guarantee a fallback path, you can add on an `.otherwise` path at the end of the branch chain. After the selected path action completes, `ActionBranch` applies the path's optional transformer to the result and forwards the content through its own output conduit to the next sequence step, recording one `ActionResult` with origin `ActionResponseOrigin.branch`.

In the example below, if there are images passed-in from the previous step, it will process the images with a filter. If instead the content is text, it will render the text into an image. If neither was provided, it will choose the fallback action.

```swift
let branch = ActionBranchConfiguration<AppInteractorType, AppContentType>()
    .branch(when: HasImagesCondition(), action: processImageStep)
    .branch(when: HasTextCondition(),   action: renderTextStep)
    .otherwise(fallbackAction)

let config = ActionSequenceConfiguration<AppInteractorType, AppContentType>()
    .step(branch)
    .step(nextStep)
```

### Fallback Behavior

To provide a fallback action that runs in the case that no branch conditions match, you can add an `.otherwise(_:)` step at the end of the branch chain. Two built-in convenience chain methods cover the most common fallback patterns:

```swift
.otherwise(.skip)   // sequence continues; branch contributes no result
.otherwise(.fail)   // sequence stops and returns partial results as a failure
```

### Per-Branch Transformers

Each branch path accepts an optional output transformer that transforms the output of its action before it exits the branch. This is useful when different branches produce different shapes of content and the next sequence step expects a consistent one:

```swift
ActionBranchConfiguration<AppInteractorType, AppContentType>()
    .branch(when: HasImagesCondition(), action: imageStep, transformer: DataToImageTransformer())
    .branch(when: HasBackupImageCondition(), action: retrieveBackup)
    .otherwise(.skip)
```

### Conditions

Three built-in condition types ship with Destinations:

**`BooleanCondition`** tests a single `Bool` value. The condition passes when the value is `true`. Chaining `.negated()` on it turns the value expectation to `false` for the condition to pass.
```swift
BooleanCondition<AppContentType>(isOnline)           // returns true when isOnline == true
BooleanCondition<AppContentType>(isOnline).negated() // returns true when isOnline == false
```

**`AllSatisfyCondition`** takes an array of conditions and passes when all of them pass (logical AND):
```swift
AllSatisfyCondition(conditions: [IsOnlineCondition(), HasImagesCondition()])
```

**`AnySatisfyCondition`** takes an array of conditions and passes when at least one of the conditions passes (logical OR):
```swift
AnySatisfyCondition(conditions: [IsOnlineCondition(), HasCachedDataCondition()])
```

All condition types support the `.negated()` chain method, returning a `NegatedCondition` that passes whenever the original wouldn't:

```swift
IsOnlineCondition().negated() // passes when offline
```

### Custom Conditions

To create your own custom condition, implement `BranchConditionable` and evaluate the branch's incoming content:

```swift
struct HasImagesCondition: BranchConditionable {
    typealias ContentType = AppContentType

    func evaluate(content: AppContentType?) -> Bool {
        guard case .images(let images) = content else { return false }
        return !images.isEmpty
    }
}
```

Like the built-in condition classes, your custom conditions automatically support `.negated()` and are composable with `AllSatisfyCondition` and `AnySatisfyCondition`.

## Running a Sequence

There's two ways to run an action sequence. Both variants of the `performActions` method are `async` and return a `Result` once the whole pipeline finishes (or fails). 

The first way is to assign a `ActionSequenceConfiguration` or `ActionGroupConfiguration` to an Event in a Provider's `interactorsData` dictionary (they both conform to `InteractorConfiguring`), and then call `performActions(for:content:)` on a Destination with that Event. The optional `content` parameter seeds the first step with initial data.

```swift
let result = await destination.performActions(for: .retrievalEvent, content: nil)
```

The second way is by creating an `ActionSequenceConfiguration` at runtime and passing it directly into `performActions(configuration:content:)`. This allows you to create the sequence steps dynamically and avoids having to create a new Event type for every action sequence you wish to run. The optional `content` parameter seeds the first step with initial data.

```swift
let result = await destination.performActions(configuration: config, content: nil)
```

### Safety checks

Action sequences and groups can be registered at Provider build-time and tied to a specific Event, just like regular Interactor requests, which allows the built-in preflight checks to verify that each Interactor used is attached to the Destination. However their configuration objects can also be built at runtime and passed directly via `performActions(configuration:content:)` without an assigned Event. This means that they do not get the same safety check until they are run. If any of the Interactors their child actions use are missing, `performActions(...)` returns an `DestinationsError.unregisteredInteractor` error immediately (before any steps are run), so you'll get an early fail rather than a mid-sequence failure. Still, calling action sequences at runtime is inherently less safe due to this, so be sure to assign the Interactors you want to use in the Provider.

## Cancellation

The sequence runs inside a Swift structured `Task`. `ActionSequence` and `ActionGroup` support Task cancellation. If you save a reference to the enclosing Task you can call `cancel()` on it to cancel the in-progress sequence. A good place to call this is in the state model's `cleanupResources()` method, which is called when the model's Destination is removed from the Flow.

```swift
var sequenceTask: Task<Void, Never>?

sequenceTask = Task { [weak destination] in
    let result = await destination?.performActions(configuration: sequenceActions)
    ...
}

// Call to cancel mid-sequence
sequenceTask?.cancel()
```

In the case that a sequence is cancelled, it returns an `ActionError.cancelled` error with an `ActionCollectionResults` object containing all action results prior to the cancellation:

```swift
case .failure(let error):
    if case ActionError<ContentType>.cancelled(partialResults: let partialResults) = error {
        let completedSteps = partialResults.results.compactMap { $0.content?.rawValue }.joined(separator: ", ")
    }
```

## Reading Results

On success, `performActions` returns `ActionCollectionResults<ContentType>` which contains an array of `ActionResult` values representing every action run in the sequence, with the results in order that they were performed. An `ActionResult` is generated for any action that is performed, regardless of whether it succeeds or fails. A step which is an `ActionGroup` contributes a single result whose `.origin` is `.group(results:)`, which carries the individual child results inside it.

You can look up a specific step's result with the `last(identifier:)` method. The identifier is what you associated to its configuration object. What's returned is an `ActionResult` object containing the Result object from that action containing either the output content or an Error, as well as metadata like the origin and any child results.

```swift
if let saveResult = outputs.last(identifier: StepType.save) {
    let savedContent = saveResult.content
}
```

To collect every result with a given identifier (useful when the same identifier appears across parallel group children):

```swift
let allRetrievalResults = outputs.results(matching: StepType.retrieve)
```

## Error Handling

If a sequence step fails, or if a Transformer or Merger object fails, the sequence stops immediately and returns a Result `.failure` with an `ActionError.failed(partialResults:error:)` error. It contains the results of the steps that ran, including the failing step's own result, as well as the specific Error which triggered the failure. A few cases return a different error: a group whose child fails returns `ActionError.cancelled(partialResults:)`, as described in [Child failure behavior](#child-failure-behavior), as does a branch's `.otherwise(.fail)` fallback, and a branch path's own transformer returns the Error it threw directly.

```swift
let result = await destination.performActions(configuration: config)

switch result {
    case .success(let results):
        // ...
    case .failure(let error):
        if case ActionError<ContentType>.failed(partialResults: let partial, error: let failureError) = error {
            print("Sequence failed after running \(partial.results.count) step(s) due to \(failureError).")
            let stepsRun = partial.results.map { "\($0.origin)" }.joined(separator: ", ")
            print("Steps run: \(stepsRun)")
        }
}
```

## Further information

Please see the **[ActionSequence demo project](../Examples/SwiftUI/ActionSequence/)** for a complete example, showing off action collections and branching in a pragmatic use case.
