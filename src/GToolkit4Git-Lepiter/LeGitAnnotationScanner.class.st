Class {
	#name : #LeGitAnnotationScanner,
	#superclass : #SmaCCScanner,
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #'generated-initialization' }
LeGitAnnotationScanner class >> initializeKeywordMap [
	keywordMap := Dictionary new.
	#(#(5 'commit' 2) #(5 'label' 3))
		do: [ :each | 
			(keywordMap at: each first ifAbsentPut: [ Dictionary new ])
				at: (each at: 2)
				put: each last ].
	^ keywordMap
]

{ #category : #generated }
LeGitAnnotationScanner >> emptySymbolTokenId [
	^ 20
]

{ #category : #generated }
LeGitAnnotationScanner >> errorTokenId [
	^ 21
]

{ #category : #generated }
LeGitAnnotationScanner >> scanForToken [
	self step.
	currentCharacter == $= ifTrue: [ ^ self recordAndReportMatch: #(1) ].
	currentCharacter == $| ifTrue: [ ^ self recordAndReportMatch: #(4) ].
	(currentCharacter isSeparator or: [ currentCharacter == Character pageUp ])
		ifTrue: [ [ self recordMatch: #(6).
			self step.
			currentCharacter isSeparator or: [ currentCharacter == Character pageUp ] ]
				whileTrue.
			^ self reportLastMatch ].
	(currentCharacter <= ${ or: [ currentCharacter >= $~ ])
		ifTrue: [ [ self recordMatch: #(5).
			self step.
			currentCharacter <= Character backspace
				or: [ (currentCharacter between: (Character value: 14) and: Character arrowDown)
						or: [ (currentCharacter between: $! and: $<)
								or: [ (currentCharacter between: $> and: ${) or: [ currentCharacter >= $~ ] ] ] ] ]
				whileTrue ].
	^ self reportLastMatch
]

{ #category : #generated }
LeGitAnnotationScanner >> tokenActions [
	^ #(nil nil nil nil nil #whitespace)
]
