import {
  Flex,
  Modal,
  ModalBody,
  ModalCloseButton,
  ModalContent,
  ModalFooter,
  ModalHeader,
  ModalOverlay,
  Text,
} from '@invoke-ai/ui-library';
import ScrollableContent from 'common/components/OverlayScrollbars/ScrollableContent';
import { buildUseDisclosure } from 'common/hooks/useBoolean';
import { supportVideos } from 'features/system/components/VideosModal/data';
import { VideoCardList } from 'features/system/components/VideosModal/VideoCardList';
import { memo } from 'react';
import { Trans, useTranslation } from 'react-i18next';

export const [useVideosModal] = buildUseDisclosure(false);

const DiscordLink = () => {
  const { t } = useTranslation();
  return <Text as="span" fontWeight="semibold">{t('common.contactAdministratorLabel')}</Text>;
};

const components = {
  DiscordLink: <DiscordLink />,
};

export const VideosModal = memo(() => {
  const { t } = useTranslation();
  const videosModal = useVideosModal();

  return (
    <Modal isOpen={videosModal.isOpen} onClose={videosModal.close} size="2xl" isCentered useInert={false}>
      <ModalOverlay />
      <ModalContent maxH="60vh" h="60vh">
        <ModalHeader bg="none">{t('supportVideos.supportVideos')}</ModalHeader>
        <ModalCloseButton />
        <ModalBody>
          <ScrollableContent>
            <Flex flexDir="column" gap={4}>
              <Flex flexDir="column" gap={2} pb={2}>
                <Text fontSize="md">
                  <Trans i18nKey="supportVideos.studioSessionsDesc" components={components} />
                </Text>
              </Flex>
              <VideoCardList category={t('supportVideos.supportVideos')} videos={supportVideos} />
            </Flex>
          </ScrollableContent>
        </ModalBody>
        <ModalFooter />
      </ModalContent>
    </Modal>
  );
});

VideosModal.displayName = 'VideosModal';
