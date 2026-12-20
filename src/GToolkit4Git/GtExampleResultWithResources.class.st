"
I hold the result of an example together with the temporary resources it depends on, e.g. a {{gtClass:GtTemporaryGitRepository}}. I keep the resources reachable for as long as the result is explored, so unmanaged runs do not lose them to finalization. I am for results that have no place to store resources themselves. I show the views of the original result in {{gtMethod:GtExampleResultWithResources>>#gtResultViewsFor:}}. See {{gtClass:GtExampleResultWithResourcesExamples}}.
"
Class {
	#name : #GtExampleResultWithResources,
	#superclass : #Object,
	#instVars : [
		'result',
		'resources'
	],
	#category : #'GToolkit4Git-Temporary'
}

{ #category : #'instance creation' }
GtExampleResultWithResources class >> result: aResult resources: aCollection [
	^ self new
		result: aResult;
		resources: aCollection;
		yourself
]

{ #category : #views }
GtExampleResultWithResources >> gtResourcesFor: aView [
	<gtView>
	^ aView list
		title: 'Resources';
		priority: 10;
		items: [ self resources ]
]

{ #category : #views }
GtExampleResultWithResources >> gtResultViewsFor: aView [
	<gtView>
	^ aView composite
		title: 'Result';
		priority: 1;
		collectorDo: [ :aCollector | aCollector fromObject: result ]
]

{ #category : #printing }
GtExampleResultWithResources >> printOn: aStream [
	aStream
		nextPutAll: 'Result of ';
		print: result
]

{ #category : #accessing }
GtExampleResultWithResources >> resources [
	^ resources ifNil: [ #() ]
]

{ #category : #accessing }
GtExampleResultWithResources >> resources: aCollection [
	resources := aCollection
]

{ #category : #accessing }
GtExampleResultWithResources >> result [
	^ result
]

{ #category : #accessing }
GtExampleResultWithResources >> result: anObject [
	result := anObject
]
