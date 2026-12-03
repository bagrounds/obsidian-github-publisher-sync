module Automation.HttpFailure
  ( describeHttpException
  ) where

import Data.Text (Text)
import qualified Data.Text as T
import Network.HTTP.Client (HttpException (..))

-- | Names the transport failure without echoing the request, whose URL or
-- headers may carry credentials that must stay out of public logs.
describeHttpException :: HttpException -> Text
describeHttpException = \case
  HttpExceptionRequest _ content -> T.takeWhile (/= ' ') (T.pack (show content))
  InvalidUrlException _ reason -> "InvalidUrl: " <> T.pack reason
