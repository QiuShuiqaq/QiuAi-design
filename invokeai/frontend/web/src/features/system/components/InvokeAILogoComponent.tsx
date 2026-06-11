import { Box, Text, Tooltip } from '@invoke-ai/ui-library';
import { memo, useMemo, useRef } from 'react';
import { useGetAppVersionQuery } from 'services/api/endpoints/appInfo';

const InvokeAILogoComponent = () => {
  const { data: appVersion } = useGetAppVersionQuery();
  const ref = useRef(null);
  const tooltip = useMemo(() => {
    if (appVersion) {
      return <Text fontWeight="semibold">v{appVersion.version}</Text>;
    }
    return null;
  }, [appVersion]);

  return (
    <Tooltip placement="right" label={tooltip} p={1} px={2} gutter={16}>
      <Box
        ref={ref}
        w="24px"
        h="24px"
        minW="24px"
        minH="24px"
        display="flex"
        alignItems="center"
        justifyContent="center"
        borderRadius="md"
        bg="base.900"
        color="accent.300"
        fontSize="16px"
        fontWeight="700"
        userSelect="none"
      >
        Q
      </Box>
    </Tooltip>
  );
};

export default memo(InvokeAILogoComponent);
